import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/late_notice_notifier.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/domain/interface/port/late_notice.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:riverpod/riverpod.dart';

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
  late ProviderContainer app;
  late LateNoticeNotifier notifier;
  late List<ParkingIssue?> seen;

  setUp(() {
    device = _Device();
    app = ProviderContainer.test(
      overrides: [deviceNoticeProvider.overrideWithValue(device)],
    );
    seen = [];
    app.listen(
      lateNoticeProvider,
      (_, issue) => seen.add(issue),
      fireImmediately: true,
    );
    notifier = app.read(lateNoticeProvider.notifier);
  });

  test('늦게 온 문제를 앱과 휴대폰에 함께 알린다', () {
    notifier
      ..waitFor('a')
      ..prepare()
      ..entrust('a', {ParkingIssue.road})
      ..finish('a', issue: ParkingIssue.road);
    expect(seen.last, ParkingIssue.road);
    expect(device.calls, [
      'waitFor a',
      'prepare',
      'entrust a 1',
      'finish a road',
    ]);
  });

  test('문제없는 답은 떠 있는 알림을 지우지 않는다', () {
    notifier
      ..waitFor('a')
      ..finish('a', issue: ParkingIssue.road)
      ..finish('a');
    expect(seen.last, ParkingIssue.road);
  });

  test('새 사진을 보거나 새로 타면 앞 반납의 알림을 치운다', () {
    notifier
      ..waitFor('a')
      ..finish('a', issue: ParkingIssue.road)
      ..waitFor('b');
    expect(seen.last, isNull);
    notifier
      ..finish('b', issue: ParkingIssue.fallen)
      ..clear();
    expect(seen.last, isNull);
  });

  test('새로 타도 새 사진을 찍기 전이면 앞 반납의 문제를 알린다', () {
    notifier
      ..waitFor('a')
      ..clear()
      ..finish('a', issue: ParkingIssue.road);
    expect(seen.last, ParkingIssue.road);
    expect(device.calls.last, 'finish a road');
  });

  test('새 사진을 찍은 뒤에 온 앞 반납의 문제는 알리지 않는다', () {
    notifier
      ..waitFor('a')
      ..waitFor('b')
      ..finish('a', issue: ParkingIssue.road);
    expect(seen.last, isNull);
    expect(device.calls.last, 'finish a null', reason: '기다리기는 끝낸다');
    notifier.finish('b', issue: ParkingIssue.fallen);
    expect(seen.last, ParkingIssue.fallen);
  });

  test('화면이 닫힌 뒤에 온 답은 휴대폰에만 알리고 오류를 내지 않는다', () {
    notifier.waitFor('a');
    app.dispose();
    notifier
      ..finish('a', issue: ParkingIssue.road)
      ..clear();
    expect(seen.last, isNull);
    expect(device.calls.last, 'finish a road');
  });
}
