import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/return_cubit.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';

void main() {
  test('반납 번호는 32자리이고 겹치지 않는다', () {
    final ids = {for (var i = 0; i < 1000; i++) ReturnCubit.randomId()};
    expect(ids, hasLength(1000));
    expect(ids.every(RegExp(r'^[0-9a-f]{32}$').hasMatch), isTrue);
  });

  test('사진 번호는 서버가 읽는 모양이고 세계 표준시로 적는다', () {
    final now = DateTime.parse('2026-12-27T13:38:07.123+09:00');
    expect(
      ParkingPhoto.newId(now),
      matches(RegExp(r'^20261227T043807-[0-9a-f]{8}$')),
    );
  });
}
