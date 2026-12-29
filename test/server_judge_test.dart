@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/application/check_parking.dart';
import 'package:return_assistant/data/api_client.dart';
import 'package:return_assistant/data/server_feedback.dart';
import 'package:return_assistant/data/server_judge.dart';
import 'package:return_assistant/domain/parking_judge.dart';
import 'package:return_assistant/domain/return_draft.dart';
import 'package:return_assistant/domain/return_policy.dart';
import 'package:return_assistant/domain/return_server.dart';
import 'package:return_assistant/domain/result.dart';
import 'package:return_assistant/domain/server_answer.dart';

const _fine = {
  'vehicle': true,
  'where': '보도 위',
  'visible': true,
  'on_tactile': false,
  'blocks_crosswalk': false,
  'fallen': false,
  'on_road': false,
};

class _Paid implements ReturnServer {
  @override
  Future<Receipt> finish(ReturnDraft draft) async =>
      const Receipt(minutes: 1, fare: 1200);
}

void main() {
  test('문제가 없으면 잘 세운 것으로 본다', () {
    final verdict = verdictFrom(_fine);
    expect(verdict.issue, isNull);
    expect(verdict.confidence, 1);
  });

  test('쓰러져 점자블록을 막으면 점자블록을 먼저 알린다', () {
    final verdict = verdictFrom({..._fine, 'on_tactile': true, 'fallen': true});
    expect(verdict.issue, ParkingIssue.tactilePaving);
  });

  for (final key in _fine.keys.where((key) => key != 'where')) {
    test('답에 $key가 빠지면 잘 세운 것으로 보지 않는다', () {
      expect(() => verdictFrom({..._fine}..remove(key)), throwsStateError);
    });
  }

  test('잘 보이지 않으면 문제가 있다고 해도 확신하지 않는다', () {
    final verdict = verdictFrom({
      ..._fine,
      'visible': false,
      'on_tactile': true,
    });
    expect(verdict.confidence, 0);
  });

  test('기기가 없다고 하면 다시 찍기를 안내할 문제로 본다', () {
    final verdict = verdictFrom({..._fine, 'vehicle': false, 'visible': false});
    expect(verdict.issue, ParkingIssue.noVehicle);
    expect(verdict.confidence, 1);
  });

  test('알릴 수 있는 때까지만 판정을 기다린다', () {
    expect(ServerJudge.answerLimit, CheckParking.lateLimit);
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
    List<int> received = [];

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        asked = request;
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
      judge = ServerJudge(api, onAnswer: answers.add);
      feedback = ServerFeedback(api);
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
      final receipt = await ReportingServer(_Paid(), feedback).finish(draft);
      expect(receipt.fare, 1200);
    });

    test('서버가 꺼져 있으면 연결 안 됨으로 본다', () async {
      expect(await feedback.connect(), isNull);
      await server.close(force: true);
      expect(await feedback.connect(), Failure.unreachable);
      expect(await feedback.label('shot-1', right: true), isFalse);
    });
  });
}
