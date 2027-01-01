@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/features/return/application/use_case/check_parking.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/infrastructure/fake/no_notice.dart';
import 'package:return_assistant/features/return/infrastructure/server/judge_client.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_judge.dart';

String _reply(String status, [String body = '{}']) =>
    'HTTP/1.1 $status\r\ncontent-length: ${body.length}\r\n\r\n$body';

/// 사진을 다 받기 전에 한 번만 답한다. 바쁜 서버는 흔히 이렇게 거절한다.
void _say(Socket socket, String text) {
  var said = false;
  socket.listen((_) {
    if (!said) socket.write(text);
    said = true;
  }, onError: (_) {});
}

/// 요구사항 R1. 판정 서버와의 통신이 어떻게 나빠도 4초 안에 반납을 이어 간다.
/// 실제 소켓과 실제 시간을 쓴다.
void main() {
  for (final (name, act) in <(String, void Function(Socket)?)>[
    ('비행기 모드처럼 아예 닿지 않음', null),
    ('연결되고 아무 말이 없음', (socket) => socket.listen((_) {}, onError: (_) {})),
    ('사진을 받지 않음', (socket) => socket.listen((_) {}).pause()),
    ('연결되자마자 끊김', (socket) => socket.destroy()),
    (
      '사진을 보내는 중에 끊김',
      (socket) => socket.listen((_) => socket.destroy(), onError: (_) {}),
    ),
    (
      '답이 중간에 멈춤',
      (socket) =>
          _say(socket, 'HTTP/1.1 200 OK\r\ncontent-length: 999\r\n\r\n{'),
    ),
    ('트래픽이 몰려 503', (socket) => _say(socket, _reply('503 Busy'))),
    ('한도를 넘어 429', (socket) => _say(socket, _reply('429 Slow Down'))),
    (
      '와이파이 로그인 화면',
      (socket) => _say(socket, _reply('200 OK', '<html>login</html>')),
    ),
    (
      '와이파이 로그인 화면으로 넘김',
      (socket) => _say(
        socket,
        'HTTP/1.1 302 Found\r\nlocation: http://127.0.0.1:1/\r\n'
        'content-length: 0\r\n\r\n',
      ),
    ),
  ]) {
    test('$name: 4초 안에 반납을 이어 간다', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = server.port;
      final sockets = <Socket>[];
      if (act == null) await server.close();
      server.listen((socket) {
        sockets.add(socket);
        unawaited(socket.done.catchError((_) {}));
        act?.call(socket);
      });
      final api = ApiClient(
        Uri.parse('http://127.0.0.1:$port/'),
        token: 'app',
        log: (_) {},
      );
      final folder = await Directory.systemTemp.createTemp('photo');
      // 소켓이 한 번에 삼키지 못하게 실제 사진보다 크게 만든다.
      final photo = File('${folder.path}/a.jpg')
        ..writeAsBytesSync(List.filled(8 << 20, 7));
      addTearDown(() async {
        api.close();
        for (final socket in sockets) {
          socket.destroy();
        }
        await server.close();
        await folder.delete(recursive: true);
      });
      final unexpected = <Object>[];
      final check = CheckParking(
        judge: ServerJudge(JudgeClient(api), onAnswer: (_) {}),
        policy: () => const ReturnPolicy(stage: RolloutStage.advise),
        notice: NoNotice(),
        onLate: (_) {},
        onUnexpected: (error, _) => unexpected.add(error),
      );

      final time = Stopwatch()..start();
      final decision = await check(
        ParkingPhoto('photo', path: photo.path),
        retakes: 0,
      );
      expect(time.elapsed, lessThan(const Duration(milliseconds: 4500)));
      expect(decision, const Accept(review: ReviewReason.noAnswer));
      expect(unexpected, isEmpty);
    });
  }
}
