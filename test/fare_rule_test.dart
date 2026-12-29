import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/domain/value_object/fare_rule.dart';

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

  for (final (minutes, fare, discount) in [
    (1, 500, 600),
    (10, 500, 1500),
    (11, 600, 1500),
  ]) {
    test('$minutes분 타면 멤버십으로 $discount원 덜 낸다', () {
      const member = FareRule(
        unlock: 1000,
        perMinute: 100,
        flatStart: FlatStart(minutes: 10, fare: 500),
      );
      final receipt = member.price(Duration(minutes: minutes));
      expect(receipt.fare, fare);
      expect(receipt.discount, discount);
      expect(receipt.fullFare, rule.price(Duration(minutes: minutes)).fare);
    });
  }

  test('할인가가 더 비싸면 원래 요금을 받는다', () {
    const member = FareRule(
      unlock: 100,
      perMinute: 100,
      flatStart: FlatStart(minutes: 10, fare: 500),
    );
    final receipt = member.price(const Duration(minutes: 1));
    expect((receipt.fare, receipt.discount), (200, 0));
  });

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
