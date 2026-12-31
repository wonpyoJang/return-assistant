import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/device/device_draft_repository.dart';
import 'package:return_assistant/features/return/infrastructure/device/draft_client.dart';
import 'package:return_assistant/features/return/infrastructure/dto/draft_dto.dart';

import 'memory_prefs.dart';

const _saved = {
  'return_id': 'return-1',
  'pressed_at_ms': 1798500000000,
  'step': 'sending',
  'retakes': 1,
  'photo_id': 'photo-1',
  'review': 'stillBlocked',
};

const _issues = {
  'issues': ['tactilePaving', 'road'],
};

void main() {
  final prefs = MemoryPrefs();
  final lines = <String>[];
  final drafts = DeviceDraftRepository(
    DraftClient(PrefsClient(prefs: prefs, log: lines.add)),
  );

  setUp(() {
    prefs.text = null;
    lines.clear();
  });

  test('휴대폰에 남은 기록을 그대로 읽고 쓴다', () {
    final draft = DraftDto.fromJson({..._saved, ..._issues}).toDraft();
    expect(draft.returnId, 'return-1');
    expect(draft.step, DraftStep.sending);
    expect(draft.review, ReviewReason.stillBlocked);
    expect(draft.issues, {ParkingIssue.tactilePaving, ParkingIssue.road});
    expect(DraftDto.of(draft).toJson(), {..._saved, ..._issues});
  });

  test('확인된 문제를 남기지 않던 때의 기록도 이어 간다', () {
    expect(DraftDto.fromJson(_saved).toDraft().issues, isNull);
  });

  for (final issues in <Object>[
    ['road', 'fromNewerApp'],
    [7],
    'road',
  ]) {
    test('$issues: 모르는 문제가 섞이면 확인하지 못한 것으로 읽는다', () {
      final dto = DraftDto.fromJson({..._saved, 'issues': issues});
      expect(dto.toDraft().returnId, 'return-1');
      expect(dto.toDraft().issues, isNull);
    });
  }

  test('모르는 확인 까닭이 있어도 반납을 이어 가고 확인 목록에 남긴다', () {
    final dto = DraftDto.fromJson({..._saved, 'review': 'fromNewerApp'});
    expect(dto.toDraft().returnId, 'return-1');
    expect(dto.toDraft().review, ReviewReason.noAnswer);
  });

  test('찍는 중인 기록은 사진과 까닭이 없는 채로 돌아온다', () async {
    final draft = ReturnDraft(
      returnId: 'return-1',
      pressedAt: DateTime.utc(2026, 12, 29),
    );
    await drafts.save(draft);
    expect(await drafts.load(), draft);
    expect(lines, isEmpty);
  });

  test('기록이 없으면 까닭도 남기지 않는다', () async {
    expect(await drafts.load(), isNull);
    expect(lines, isEmpty);
  });

  for (final (name, text) in [
    ('쓰다가 끊긴 글', '{"return_id": "return-1", "pres'),
    ('객체가 아닌 JSON', '[1]'),
    ('빈 글', ''),
    ('모르는 단계', jsonEncode({..._saved, 'step': 'fromNewerApp'})),
    for (final key in _saved.keys)
      ('$key가 빠진 기록', jsonEncode({..._saved}..remove(key))),
    ('번호가 숫자인 사진', jsonEncode({..._saved, 'photo_id': 7})),
  ]) {
    test('$name: 없는 기록으로 보고 까닭을 남긴다', () async {
      prefs.text = text;
      expect(await drafts.load(), isNull);
      expect(lines.single, startsWith('read return_draft: '));
      expect(lines.single, isNot(contains('return-1')));
    });
  }

  test('저장소가 고장 나면 던지지 않고 까닭만 남긴다', () async {
    final draft = DraftDto.fromJson(_saved).toDraft();
    prefs.broken = true;
    addTearDown(() => prefs.broken = false);
    expect(await drafts.load(), isNull);
    await drafts.save(draft);
    await drafts.clear();
    expect(lines, [
      'read return_draft: PlatformException',
      'write return_draft: PlatformException',
      'remove return_draft: PlatformException',
    ]);
  });
}
