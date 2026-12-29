import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/data/draft_json.dart';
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
}
