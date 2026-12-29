import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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
  setUp(() => router = appRouter(ride: (_) => const _Ride()));
  tearDown(() => router.dispose());

  String place() => router.routerDelegate.currentConfiguration.uri.path;

  testWidgets('앱을 켜면 주행 화면에서 시작한다', (tester) async {
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await tester.pumpAndSettle();
    expect(find.text('주행 0'), findsOneWidget);
    expect(place(), AppPaths.ride);
  });

  for (final unknown in ['/', '/none', '/ride/none']) {
    testWidgets('$unknown: 모르는 주소면 주행 화면으로 보낸다', (tester) async {
      await tester.pumpWidget(ReturnAssistantApp(router: router));
      await tester.pumpAndSettle();
      router.go(unknown);
      await tester.pumpAndSettle();
      expect(find.text('주행 0'), findsOneWidget);
      expect(place(), AppPaths.ride);
    });
  }

  testWidgets('기기의 밝기가 바뀌어도 하던 일을 잃지 않는다', (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(ReturnAssistantApp(router: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('주행 0'));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(find.text('주행 1'), findsOneWidget);
  });
}
