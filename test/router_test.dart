import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/app/landing.dart';
import 'package:return_assistant/app/router.dart';
import 'package:return_assistant/main.dart';

class _Ride extends StatefulWidget {
  const _Ride();

  @override
  State<_Ride> createState() => _RideState();
}

class _RideState extends State<_Ride> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _taps++),
    child: Text('주행 $_taps'),
  );
}

void main() {
  late GoRouter router;
  setUp(
    () => router = appRouter(
      ride: (_) => const _Ride(),
      faultReport: (_) => const Text('신고'),
      places: (_) => const Text('찾기'),
      parkings: (_) => const Text('내 주차'),
      parking: (id) => Text('기록 $id'),
      scan: (_) => const Text('찍기'),
      bike: (landing) => Text('자전거 ${landing.number}'),
    ),
  );
  tearDown(() => router.dispose());

  String place() => router.routerDelegate.currentConfiguration.uri.path;

  testWidgets('앱을 켜면 주행 화면에서 시작한다', (tester) async {
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await tester.pumpAndSettle();
    expect(find.text('주행 0'), findsOneWidget);
    expect(place(), AppPaths.ride);
  });

  for (final unknown in [
    '/',
    '/none',
    '/ride/none',
    '/b',
    AppPaths.faultReport,
    AppPaths.places,
    AppPaths.parkings,
    '${AppPaths.parkings}/return-1',
  ]) {
    testWidgets('$unknown: 모르는 주소면 주행 화면으로 보낸다', (tester) async {
      await tester.pumpWidget(ReturnAssistantApp(router: router));
      await tester.pumpAndSettle();
      router.go(unknown);
      await tester.pumpAndSettle();
      expect(find.text('주행 0'), findsOneWidget);
      expect(place(), AppPaths.ride);
    });
  }

  for (final stopRiding in [true, false, null]) {
    testWidgets('신고를 $stopRiding로 닫으면 하던 주행으로 돌아온다', (tester) async {
      await tester.pumpWidget(ReturnAssistantApp(router: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('주행 0'));
      await tester.pump();
      final closed = openFaultReport(tester.element(find.text('주행 1')));
      await tester.pumpAndSettle();
      expect(find.text('신고'), findsOneWidget);
      router.pop(stopRiding);
      await tester.pumpAndSettle();
      expect(await closed, stopRiding ?? false);
      expect(find.text('주행 1'), findsOneWidget);
    });
  }

  testWidgets('주차 기록은 앱 안에서만 열리고 한 겹씩 닫힌다', (tester) async {
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주행 0'));
    await tester.pump();
    final ride = tester.element(find.text('주행 1'));
    openParkings(ride);
    await tester.pumpAndSettle();
    expect(find.text('내 주차'), findsOneWidget);
    openParking(tester.element(find.text('내 주차')), 'a/b 1');
    await tester.pumpAndSettle();
    expect(find.text('기록 a/b 1'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('내 주차'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('주행 1'), findsOneWidget);
  });

  testWidgets('두 번 눌러도 주차 기록은 한 번만 뜬다', (tester) async {
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await tester.pumpAndSettle();
    final ride = tester.element(find.text('주행 0'));
    openParkings(ride);
    await tester.pump();
    openParkings(ride);
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('주행 0'), findsOneWidget);
  });

  testWidgets('휴대폰의 밝기가 바뀌어도 하던 일을 잃지 않는다', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주행 0'));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(find.text('주행 1'), findsOneWidget);
  });
}
