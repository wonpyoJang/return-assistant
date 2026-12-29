import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/bike_check/domain/value_object/bike_number.dart';

void main() {
  test('자전거에 적힌 모양이면 받는다', () {
    expect(BikeNumber.tryParse('A1234')?.text, 'A1234');
  });

  for (final wrong in [
    '',
    'a1234',
    'A123',
    'A12345',
    '1234A',
    'A1234\n',
    ' A1234',
    'A１２３４',
    '../ride',
    '<b>A1234</b>',
  ]) {
    test('${wrong.trim()}은 받지 않는다', () {
      expect(BikeNumber.tryParse(wrong), isNull);
    });
  }
}
