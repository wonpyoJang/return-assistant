import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/late_notice_cubit.dart';
import 'package:return_assistant/features/return/domain/interface/port/late_notice.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';

class _Device implements LateNotice {
  final calls = <String>[];

  @override
  void waitFor(String photoId) => calls.add('waitFor $photoId');

  @override
  void prepare() => calls.add('prepare');

  @override
  void entrust(String photoId, Set<ParkingIssue> issues) =>
      calls.add('entrust $photoId ${issues.length}');

  @override
  void finish(String photoId, {ParkingIssue? issue}) =>
      calls.add('finish $photoId ${issue?.name}');
}

void main() {
  late _Device device;
  late LateNoticeCubit cubit;

  setUp(() {
    device = _Device();
    cubit = LateNoticeCubit(device: device);
  });
  tearDown(() => cubit.close());

  test('늦게 온 문제를 앱과 기기에 함께 알린다', () {
    cubit
      ..waitFor('a')
      ..prepare()
      ..entrust('a', {ParkingIssue.road})
      ..finish('a', issue: ParkingIssue.road);
    expect(cubit.state, ParkingIssue.road);
    expect(device.calls, [
      'waitFor a',
      'prepare',
      'entrust a 1',
      'finish a road',
    ]);
  });

  test('문제없는 답은 떠 있는 알림을 지우지 않는다', () {
    cubit
      ..waitFor('a')
      ..finish('a', issue: ParkingIssue.road)
      ..finish('a');
    expect(cubit.state, ParkingIssue.road);
  });

  test('새 사진을 보거나 새로 타면 앞 반납의 알림을 치운다', () {
    cubit
      ..waitFor('a')
      ..finish('a', issue: ParkingIssue.road)
      ..waitFor('b');
    expect(cubit.state, isNull);
    cubit
      ..finish('b', issue: ParkingIssue.fallen)
      ..clear();
    expect(cubit.state, isNull);
  });

  test('새로 타도 새 사진을 찍기 전이면 앞 반납의 문제를 알린다', () {
    cubit
      ..waitFor('a')
      ..clear()
      ..finish('a', issue: ParkingIssue.road);
    expect(cubit.state, ParkingIssue.road);
    expect(device.calls.last, 'finish a road');
  });

  test('새 사진을 찍은 뒤에 온 앞 반납의 문제는 알리지 않는다', () {
    cubit
      ..waitFor('a')
      ..waitFor('b')
      ..finish('a', issue: ParkingIssue.road);
    expect(cubit.state, isNull);
    expect(device.calls.last, 'finish a null', reason: '기다리기는 끝낸다');
    cubit.finish('b', issue: ParkingIssue.fallen);
    expect(cubit.state, ParkingIssue.fallen);
  });

  test('화면이 닫힌 뒤에 온 답은 기기에만 알리고 오류를 내지 않는다', () async {
    cubit.waitFor('a');
    await cubit.close();
    cubit
      ..finish('a', issue: ParkingIssue.road)
      ..clear();
    expect(cubit.state, isNull);
    expect(device.calls.last, 'finish a road');
  });
}
