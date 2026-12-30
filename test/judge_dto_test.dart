import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/dto/judge_dto.dart';

const _fine = {
  'vehicle': true,
  'where': '보도 위',
  'visible': true,
  'on_tactile': false,
  'blocks_crosswalk': false,
  'fallen': false,
  'on_road': false,
};

Verdict verdictFrom(Map<String, dynamic> check) =>
    JudgeCheckDto.fromJson(check).toVerdict();

void main() {
  test('문제가 없으면 잘 세운 것으로 본다', () {
    final verdict = verdictFrom(_fine);
    expect(verdict.issue, isNull);
    expect(verdict.confidence, 1);
  });

  test('쓰러져 점자블록을 막으면 점자블록을 먼저 알린다', () {
    final verdict = verdictFrom({..._fine, 'on_tactile': true, 'fallen': true});
    expect(verdict.issue, ParkingIssue.tactilePaving);
    expect(verdict.issues, {ParkingIssue.tactilePaving, ParkingIssue.fallen});
  });

  for (final key in _fine.keys) {
    test('답에 $key가 빠지면 잘 세운 것으로 보지 않는다', () {
      expect(() => verdictFrom({..._fine}..remove(key)), throwsFormatException);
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

  test('판정하지 못한 답은 까닭만 남긴다', () {
    final dto = JudgeReplyDto.fromJson({'check': null, 'error': 'busy'});
    expect((dto.check, dto.error), (null, 'busy'));
    expect(JudgeReplyDto.fromJson({}).error, isNull);
  });
}
