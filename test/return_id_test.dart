import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/return_cubit.dart';

void main() {
  test('반납 번호는 32자리이고 겹치지 않는다', () {
    final ids = {for (var i = 0; i < 1000; i++) ReturnCubit.randomId()};
    expect(ids, hasLength(1000));
    expect(ids.every(RegExp(r'^[0-9a-f]{32}$').hasMatch), isTrue);
  });
}
