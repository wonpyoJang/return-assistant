@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/application/use_case/check_parking.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_server.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/server/judge_client.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_feedback.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_judge.dart';

const _fine = {
  'vehicle': true,
  'where': '보도 위',
  'visible': true,
  'on_tactile': false,
  'blocks_crosswalk': false,
  'fallen': false,
  'on_road': false,
};

class _Answering implements ReturnServer {
  _Answering(this.result);
  final ReturnResult result;

  @override
  Future<ReturnResult> finish(ReturnDraft draft) async => result;
}

void main() {
  test('알릴 수 있는 때까지만 판정을 기다린다', () {
    expect(JudgeClient.answerLimit, CheckParking.lateLimit);
  });

  group('서버', () {
    late HttpServer server;
    late ServerJudge judge;
    late ServerFeedback feedback;
    final answers = <ServerAnswer?>[];
    late File photo;
    Map<String, Object?> reply = {};
    var status = 200;
    late HttpRequest asked;
    final paths = <String>[];
    List<int> received = [];

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        asked = request;
        paths.add(request.uri.path);
        received = await request.expand((chunk) => chunk).toList();
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(reply));
        await request.response.close();
      });
      final api = ApiClient(
        Uri.parse('http://127.0.0.1:${server.port}/api/'),
        token: 'app',
      );
      answers.clear();
      status = 200;
      final client = JudgeClient(api);
      judge = ServerJudge(client, onAnswer: answers.add);
      feedback = ServerFeedback(client);
      final folder = await Directory.systemTemp.createTemp('judge');
      photo = File('${folder.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);
      addTearDown(() async {
        api.close();
        await server.close(force: true);
        await folder.delete(recursive: true);
      });
    });

    test('사진을 보내고 답을 받는다', () async {
      reply = {
        'check': {..._fine, 'blocks_crosswalk': true},
        'seconds': 1.5,
        'id': 'shot-1',
      };
      final verdict = await judge.judge(
        ParkingPhoto('a', path: photo.path, returnId: 'r'),
      );
      expect(received, [1, 2, 3]);
      expect(answers.first, isNull, reason: '앞의 답을 먼저 치운다');
      expect((verdict as Ok).value.issue, ParkingIssue.crosswalk);
      expect(asked.uri.path, '/api/judge');
      expect(asked.headers.value('authorization'), 'Bearer app');
      expect(asked.headers.value('x-shot-id'), 'a');
      expect(asked.headers.value('x-return-id'), 'r');
      final sent = int.parse(asked.headers.value('x-sent-at')!);
      final now = DateTime.now().millisecondsSinceEpoch;
      expect(now - sent, inInclusiveRange(0, 5000));
      final answer = answers.last! as Judged;
      expect((answer.where, answer.seconds), ('보도 위', 1.5));
      expect(answer.shotId, 'shot-1');
    });

    test('기기가 없으면 AI가 쓴 위치를 넘기지 않는다', () async {
      reply = {
        'check': {..._fine, 'vehicle': false, 'where': 'not applicable'},
        'seconds': 4.4,
      };
      await judge.judge(ParkingPhoto('a', path: photo.path));
      expect((answers.last! as Judged).where, isNull);
    });

    test('거절과 서버 오류를 나눠 알린다', () async {
      for (final (code, problem) in [
        (401, Failure.denied),
        (500, Failure.failing),
      ]) {
        status = code;
        expect(await feedback.connect(), problem);
        expect(await feedback.label('shot-1', right: true), isFalse);
      }
    });

    test('약속과 다른 답이면 까닭을 남기고 실패한다', () async {
      for (final wrong in <Map<String, Object?>>[
        {'check': 'text'},
        {
          'check': {..._fine}..remove('fallen'),
          'seconds': 1,
        },
        {'check': _fine, 'seconds': null},
        {'check': _fine, 'seconds': 1, 'id': 7},
      ]) {
        reply = wrong;
        await expectLater(
          judge.judge(ParkingPhoto('a', path: photo.path)),
          completion(
            isA<Failed<Verdict, Failure>>().having(
              (r) => r.failure,
              'failure',
              Failure.unreadable,
            ),
          ),
        );
        expect((answers.last! as NoReply).problem, Failure.unreadable);
      }
    });

    test('서버에 닿지 못한 까닭도 남긴다', () async {
      await server.close(force: true);
      await expectLater(
        judge.judge(ParkingPhoto('a', path: photo.path)),
        completion(
          isA<Failed<Verdict, Failure>>().having(
            (r) => r.failure,
            'failure',
            Failure.unreachable,
          ),
        ),
      );
      expect((answers.last! as NoReply).problem, Failure.unreachable);
    });

    test('답이 없으면 실패로 알린다', () async {
      reply = {'check': null, 'error': 'APITimeoutError'};
      expect(
        judge.judge(ParkingPhoto('a', path: photo.path)),
        completion(
          isA<Failed<Verdict, Failure>>().having(
            (r) => r.failure,
            'failure',
            Failure.failing,
          ),
        ),
      );
    });

    test('서버가 까닭을 적지 않으면 상태 번호를 남긴다', () async {
      reply = {'check': null};
      status = 500;
      await judge.judge(ParkingPhoto('a', path: photo.path));
      expect((answers.last! as NotJudged).error, '500');
    });

    test('사진을 읽지 못하면 보내지 않고 까닭을 남긴다', () async {
      for (final path in [null, '/없는/사진.jpg']) {
        await judge.judge(ParkingPhoto('a', path: path));
        expect((answers.last! as NoReply).problem, Failure.noPhoto);
      }
    });

    test('의견을 사진 번호와 함께 보낸다', () async {
      reply = {'ok': true};
      expect(await feedback.label('shot-1', right: false), isTrue);
      expect(asked.uri.path, '/api/label');
      expect(jsonDecode(utf8.decode(received)), {
        'id': 'shot-1',
        'right': false,
      });
    });

    test('반납이 끝나면 어떻게 끝났는지 알린다', () async {
      reply = {'ok': true};
      final draft = ReturnDraft(returnId: 'r', pressedAt: DateTime.utc(2026));
      for (final (review, result) in [
        (null, 'passed'),
        (ReviewReason.skipped, 'skipped'),
      ]) {
        final done = draft.sending(photoId: 'a', review: review);
        expect(await feedback.report(done), isTrue);
        final sent = jsonDecode(utf8.decode(received));
        expect(sent, {'id': 'a', 'result': result});
      }
    });

    test('결과를 알리지 못해도 반납은 끝난다', () async {
      await server.close(force: true);
      final draft = ReturnDraft(
        returnId: 'r',
        pressedAt: DateTime.utc(2026),
      ).sending(photoId: 'a');
      const paid = Ok<Receipt, Failure>(Receipt(minutes: 1, fare: 1200));
      final reporting = ReportingServer(_Answering(paid), feedback);
      expect(await reporting.finish(draft), same(paid));
    });

    test('반납을 보내지 못했으면 끝났다고 알리지 않는다', () async {
      reply = {'ok': true};
      paths.clear();
      final draft = ReturnDraft(
        returnId: 'r',
        pressedAt: DateTime.utc(2026),
      ).sending(photoId: 'a');
      const lost = Failed<Receipt, Failure>(Failure.unreachable);
      final reporting = ReportingServer(_Answering(lost), feedback);
      expect(await reporting.finish(draft), same(lost));
      await feedback.connect();
      expect(paths, ['/api/judge']);
    });

    test('서버가 꺼져 있으면 연결 안 됨으로 본다', () async {
      expect(await feedback.connect(), isNull);
      await server.close(force: true);
      expect(await feedback.connect(), Failure.unreachable);
      expect(await feedback.label('shot-1', right: true), isFalse);
    });
  });
}
