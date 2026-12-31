import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/return/domain/value_object/decision.dart';
import 'package:return_assistant/features/return/domain/value_object/fare_rule.dart';
import 'package:return_assistant/features/return/domain/value_object/receipt.dart';
import 'package:return_assistant/features/return/domain/value_object/server_answer.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

/// const로 만들면 같은 객체가 되므로 실행할 때 만든다.
T _now<T>(T value) => value;

void main() {
  final makers = <String, (Object Function(), Object)>{
    'Verdict': (
      () => Verdict(issues: {ParkingIssue.road}, confidence: _now(0.9)),
      const Verdict(issues: {ParkingIssue.road}, confidence: 0.8),
    ),
    'Receipt': (
      () => Receipt(minutes: _now(3), fare: 1000),
      const Receipt(minutes: 3, fare: 1000, discount: 100),
    ),
    'FareRule': (
      () => FareRule(
        unlock: _now(500),
        perMinute: 200,
        flatStart: FlatStart(minutes: _now(10), fare: 1000),
      ),
      const FareRule(
        unlock: 500,
        perMinute: 200,
        flatStart: FlatStart(minutes: 10, fare: 900),
      ),
    ),
    'Accept': (() => Accept(review: _now(ReviewReason.unsure)), const Accept()),
    'AskToMove': (
      () => AskToMove(_now(ParkingIssue.road), canSkip: true),
      const AskToMove(ParkingIssue.road, canSkip: false),
    ),
    'Judged': (
      () => Judged(_now('인도 위'), seconds: 1.2, photoId: 'a'),
      const Judged('인도 위', seconds: 1.2, photoId: 'b'),
    ),
    'NotJudged': (() => NotJudged(), const NoReply(Failure.failing)),
    'NoReply': (
      () => NoReply(_now(Failure.timedOut)),
      const NoReply(Failure.unreachable),
    ),
  };

  for (final MapEntry(key: name, value: (make, other)) in makers.entries) {
    test('$name: 값이 같으면 같고 하나라도 다르면 다르다', () {
      expect(identical(make(), make()), isFalse);
      expect(make(), make());
      expect(make(), isNot(other));
    });
  }
}
