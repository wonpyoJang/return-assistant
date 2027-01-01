@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/interface/port/return_log.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';
import 'package:return_assistant/features/return/infrastructure/device/late_photo_client.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_late_photos.dart';
import 'package:return_assistant/features/return/infrastructure/server/judge_client.dart';
import 'package:return_assistant/features/return/infrastructure/server/late_photos.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_feedback.dart';
import 'package:return_assistant/features/return/infrastructure/server/server_judge.dart';

import 'memory_prefs.dart';

const _reply = {
  'version': 2,
  'photo': 'ok',
  'issues': <Object>[],
  'confidence': 1,
};

class _Log extends Fake implements ReturnLog {
  _Log(this.kept);
  final Map<String, List<int>> kept;

  @override
  Future<List<int>?> photo(String returnId) async => kept[returnId];
}

void main() {
  late HttpServer server;
  late int port;
  late File photo;
  late MemoryPrefs prefs;
  late DeviceDraftRepository drafts;
  late LatePhotos late;
  late ServerJudge judge;
  late ServerFeedback feedback;
  final uploads = <(String?, String?, List<int>)>[];
  final kept = <String, List<int>>{};
  final shown = <Object?>[];

  /// 앱을 다시 켠 것처럼 새로 만든다. 저장소는 그대로다.
  void openApp({int? at}) {
    final api = ApiClient(
      Uri.parse('http://127.0.0.1:${at ?? port}/api/'),
      token: 'app',
      log: (_) {},
    );
    addTearDown(api.close);
    final client = JudgeClient(api);
    late = LatePhotos(
      client,
      photos: DeviceLatePhotos(LatePhotoClient(PrefsClient(prefs: prefs))),
      drafts: drafts,
      log: _Log(kept),
    );
    judge = ServerJudge(client, onAnswer: shown.add, late: late);
    feedback = ServerFeedback(client, late: late);
  }

  setUp(() async {
    uploads.clear();
    shown.clear();
    kept
      ..clear()
      ..['r'] = [1, 2, 3];
    prefs = MemoryPrefs();
    drafts = DeviceDraftRepository(
      DraftClient(PrefsClient(prefs: MemoryPrefs())),
    );
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    port = server.port;
    server.listen((request) async {
      final body = await request.expand((chunk) => chunk).toList();
      if (request.uri.path == '/api/judge' && request.method == 'POST') {
        final headers = request.headers;
        uploads.add((
          headers.value('x-shot-id'),
          headers.value('x-return-id'),
          body,
        ));
      }
      request.response.write(jsonEncode(_reply));
      await request.response.close();
    });
    final folder = await Directory.systemTemp.createTemp('late');
    photo = File('${folder.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);
    addTearDown(() async {
      await server.close(force: true);
      await folder.delete(recursive: true);
    });
  });

  final draft = ReturnDraft(returnId: 'r', pressedAt: DateTime(2027));

  /// 서버에 닿지 못한 채 반납 한 번을 판정까지 보낸다.
  Future<void> missOnce() async {
    final closed = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final nobody = closed.port;
    await closed.close();
    openApp(at: nobody);
    await drafts.save(draft);
    final result = await judge.judge(
      ParkingPhoto('p', path: photo.path, returnId: 'r'),
    );
    expect((result as Failed).failure, Failure.unreachable);
    await late.send();
  }

  test('반납이 끝난 뒤에 같은 번호로 한 번만 올리고, 판정은 보이지 않는다', () async {
    await missOnce();
    openApp();
    await late.send();
    expect(uploads, isEmpty, reason: '반납이 아직 끝나지 않았다');

    shown.clear();
    await late.send(finished: 'r');
    expect(uploads.single.$1, 'p');
    expect(uploads.single.$2, 'r');
    expect(uploads.single.$3, [1, 2, 3]);
    expect(shown, isEmpty);

    await drafts.clear();
    openApp();
    await late.send();
    expect(uploads, hasLength(1));
  });

  test('끝난 뒤에도 닿지 못하면 앱을 다시 켜 서버에 닿을 때 올린다', () async {
    await missOnce();
    await late.send(finished: 'r');
    await drafts.clear();
    openApp();
    expect(await feedback.connect(), isNull);
    await late.send();
    expect(uploads, hasLength(1));
  });

  test('이용자가 기록을 지웠으면 올리지 않고 잊는다', () async {
    await missOnce();
    await drafts.clear();
    kept.clear();
    openApp();
    await late.send();
    expect(uploads, isEmpty);
    expect(prefs.text, isNull);
  });

  test('서버가 받은 사진은 올릴 것으로 남기지 않는다', () async {
    openApp();
    await judge.judge(ParkingPhoto('p', path: photo.path, returnId: 'r'));
    await late.send(finished: 'r');
    expect(uploads, hasLength(1));
    for (final why in Failure.values) {
      expect(
        LatePhotos.neverArrived(why),
        why == Failure.unreachable || why == Failure.insecure,
      );
    }
  });

  test('적어 둔 것이 깨졌거나 저장소가 고장 나도 던지지 않는다', () async {
    for (final text in [
      '{"photos": 3}',
      '{"photos": [{"photo_id": 1}]}',
      '[',
    ]) {
      prefs.text = text;
      openApp();
      await late.send();
    }
    prefs.broken = true;
    await missOnce();
    expect(uploads, isEmpty);
  });
}
