import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/dto/judge_dto.dart';

const _fine = {
  'version': 2,
  'photo': 'clear',
  'where': '보도 위',
  'issues': <Object>[],
  'seconds': 1.2,
  'error': '',
  'id': 'a',
};

Map<String, String> issue(
  String code, {
  String family = 'place',
  String stage = 'advise',
}) => {'code': code, 'family': family, 'stage': stage};

Verdict verdictOf(List<Object?> issues) =>
    JudgeReplyDto.fromJson({..._fine, 'issues': issues}).toVerdict();

void main() {
  test('문제가 없으면 잘 세운 것으로 본다', () {
    final verdict = verdictOf([]);
    expect(verdict.issue, isNull);
    expect(verdict.confidence, 1);
  });

  test('쓰러져 점자블록을 막으면 점자블록을 먼저 알린다', () {
    final verdict = verdictOf([
      issue('fallen', family: 'posture'),
      issue('tactile'),
    ]);
    expect(verdict.issue, ParkingIssue.tactilePaving);
    expect(verdict.issues, {ParkingIssue.tactilePaving, ParkingIssue.fallen});
  });

  test('모르는 문제는 묶음에 맞는 안내로 바꾸고, 칭찬하지 않는다', () {
    for (final (family, found) in [
      ('place', ParkingIssue.otherPlace),
      ('posture', ParkingIssue.otherPosture),
      ('photo', ParkingIssue.otherPhoto),
    ]) {
      final verdict = verdictOf([issue('brand_new', family: family)]);
      expect(verdict.issue, found);
      expect(
        const ReturnPolicy().decide(verdict, retakes: 0),
        isA<AskToMove>(),
      );
    }
  });

  test('기록만 하는 문제는 알리지 않는다', () {
    final watched = issue('entrance', stage: 'watch');
    expect(verdictOf([watched]).issues, isEmpty);
    expect(verdictOf([watched, issue('road')]).issues, {ParkingIssue.road});
  });

  test('기록만 하는 문제가 보이면 통과시키되 칭찬하지 않는다', () {
    const policy = ReturnPolicy();
    final watched = issue('entrance', stage: 'watch');
    for (final retakes in [0, 1]) {
      expect(
        policy.decide(verdictOf([watched]), retakes: retakes),
        const Accept(review: ReviewReason.watched),
      );
    }
    expect(
      policy.decide(verdictOf([watched, issue('road')]), retakes: 0),
      const AskToMove(ParkingIssue.road, canSkip: true),
    );
  });

  test('기기가 없다고 하면 다시 찍기를 안내할 문제로 본다', () {
    final verdict = verdictOf([issue('missing', family: 'photo')]);
    expect(verdict.issue, ParkingIssue.noVehicle);
    expect(verdict.confidence, 1);
  });

  test('잘 보이지 않으면 문제가 있다고 해도 확신하지 않는다', () {
    final reply = {
      ..._fine,
      'photo': 'unclear',
      'issues': [issue('road')],
    };
    expect(JudgeReplyDto.fromJson(reply).toVerdict().confidence, 0);
  });

  for (final key in _fine.keys.where((key) => key != 'error')) {
    // 사진과 옛 답이 모두 없으면 판정하지 못한 답이다.
    final broken = {..._fine, 'check': <String, Object>{}}..remove(key);
    test('답에 $key가 빠지면 잘 세운 것으로 보지 않는다', () {
      expect(() => JudgeReplyDto.fromJson(broken), throwsFormatException);
    });
  }

  test('문제의 모양이나 이름이 약속과 다르면 읽지 않는다', () {
    for (final wrong in [
      'road',
      issue('road')..remove('family'),
      issue('road', family: 'speed'),
    ]) {
      expect(() => verdictOf([wrong]), throwsFormatException);
    }
    expect(
      () => JudgeReplyDto.fromJson({..._fine, 'photo': 'blurry'}),
      throwsFormatException,
    );
  });

  test('판정하지 못한 답은 까닭만 남긴다', () {
    final dto = JudgeReplyDto.fromJson({
      'version': 2,
      'photo': null,
      'issues': <Object>[],
      'error': 'busy',
    });
    expect((dto.photo, dto.error), (null, 'busy'));
    expect(JudgeReplyDto.fromJson({}).error, isNull);
  });
}
