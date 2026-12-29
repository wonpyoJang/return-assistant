import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/data/device/draft_json.dart';
import 'package:return_assistant/domain/return_draft.dart';
import 'package:return_assistant/domain/return_policy.dart';

const _saved = {
  'returnId': 'return-1',
  'pressedAtMs': 1798500000000,
  'step': 'sending',
  'retakes': 1,
  'photoId': 'photo-1',
  'review': 'stillBlocked',
};

void main() {
  test('기기에 남은 기록을 그대로 읽고 쓴다', () {
    final draft = draftFromJson(_saved);
    expect(draft.returnId, 'return-1');
    expect(draft.step, DraftStep.sending);
    expect(draft.review, ReviewReason.stillBlocked);
    expect(draftToJson(draft), _saved);
  });

  test('모르는 확인 까닭이 있어도 반납을 이어 가고 확인 목록에 남긴다', () {
    final draft = draftFromJson({..._saved, 'review': 'fromNewerApp'});
    expect(draft.returnId, 'return-1');
    expect(draft.review, ReviewReason.noAnswer);
  });

  test('확인할 것이 없던 기록은 없는 채로 읽는다', () {
    expect(draftFromJson({..._saved, 'review': null}).review, isNull);
  });

  for (final (name, text) in [
    ('쓰다가 끊긴 글', '{"returnId": "return-1", "pres'),
    ('객체가 아닌 JSON', '[1]'),
    ('빈 글', ''),
    ('모르는 단계', jsonEncode({..._saved, 'step': 'fromNewerApp'})),
    for (final key in ['returnId', 'pressedAtMs', 'step', 'retakes'])
      ('$key가 빠진 기록', jsonEncode({..._saved}..remove(key))),
    ('번호가 숫자인 사진', jsonEncode({..._saved, 'photoId': 7})),
  ]) {
    test('$name: 없는 기록으로 보고 까닭을 남긴다', () {
      final lines = <String>[];
      expect(draftFromText(text, log: lines.add), isNull);
      expect(lines.single, startsWith('이어 갈 반납 기록을 읽지 못함'));
      expect(lines.single, isNot(contains('return-1')));
    });
  }

  test('기록이 없으면 까닭도 남기지 않는다', () {
    expect(draftFromText(null, log: (line) => fail(line)), isNull);
  });
}
