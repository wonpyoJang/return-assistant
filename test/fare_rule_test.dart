import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/domain/fare_rule.dart';
import 'package:return_assistant/domain/return_draft.dart';

void main() {
  const rule = FareRule(unlock: 1000, perMinute: 100);
  for (final (ridden, minutes, fare) in [
    (const Duration(seconds: -5), 1, 1100),
    (Duration.zero, 1, 1100),
    (const Duration(seconds: 60), 1, 1100),
    (const Duration(seconds: 61), 2, 1200),
    (const Duration(hours: 24), 1440, 145000),
    (const Duration(hours: 30), 1440, 145000),
  ]) {
    test('$ridden 타면 $minutes분 요금이다', () {
      final receipt = rule.price(ridden);
      expect(receipt.minutes, minutes);
      expect(receipt.fare, fare);
    });
  }

  test('반납을 누른 뒤 3분까지만 요금을 멈춘다', () {
    final pressedAt = DateTime.utc(2026, 12, 28, 9);
    final draft = ReturnDraft(returnId: 'r', pressedAt: pressedAt);
    Duration left(int seconds) =>
        draft.holdLeft(pressedAt.add(Duration(seconds: seconds)));
    expect(left(0), const Duration(minutes: 3));
    expect(left(179), const Duration(seconds: 1));
    expect(left(180), Duration.zero);
  });
}
