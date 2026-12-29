import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/screen_slide.dart';
import 'package:return_assistant/core/theme.dart';

enum _Page { ride, camera, loading }

Widget _switcher(
  _Page page, {
  bool still = false,
  ValueChanged<_Page>? onTap,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: child!,
  ),
  home: ScreenSwitcher(
    screen: page,
    change: (before, now) => switch (now) {
      _Page.ride => ScreenChange.pop,
      _Page.camera => ScreenChange.push,
      _Page.loading => ScreenChange.cut,
    },
    child: GestureDetector(
      onTap: () => onTap?.call(page),
      child: ColoredBox(color: Colors.white, child: Text(page.name)),
    ),
  ),
);

void main() {
  const half = Duration(milliseconds: 150);

  testWidgets('다음 화면은 오른쪽에서 밀려오고 앞 화면은 조금 밀린다', (tester) async {
    await tester.pumpWidget(_switcher(_Page.ride));
    await tester.pumpWidget(_switcher(_Page.camera));
    expect(tester.getTopLeft(find.text('camera')).dx, 800);
    await tester.pump(half);
    expect(tester.getTopLeft(find.text('camera')).dx, closeTo(400, 1));
    expect(tester.getTopLeft(find.text('ride')).dx, closeTo(-120, 1));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('camera')).dx, 0);
    expect(find.text('ride'), findsNothing);
  });

  testWidgets('돌아가면 보던 화면이 오른쪽으로 빠진다', (tester) async {
    await tester.pumpWidget(_switcher(_Page.camera));
    await tester.pumpWidget(_switcher(_Page.ride));
    await tester.pump(half);
    expect(tester.getTopLeft(find.text('camera')).dx, closeTo(400, 1));
    expect(tester.getTopLeft(find.text('ride')).dx, closeTo(-120, 1));
    await tester.pumpAndSettle();
    expect(find.text('camera'), findsNothing);
    expect(tester.getTopLeft(find.text('ride')).dx, 0);
  });

  testWidgets('움직이는 중에 또 바뀌면 바로 마지막 화면으로 간다', (tester) async {
    await tester.pumpWidget(_switcher(_Page.ride));
    await tester.pumpWidget(_switcher(_Page.camera));
    await tester.pump(half);
    await tester.pumpWidget(_switcher(_Page.loading));
    expect(tester.getTopLeft(find.text('loading')).dx, 0);
    expect(find.text('camera'), findsNothing);
    expect(find.text('ride'), findsNothing);
  });

  testWidgets('움직이는 동안에는 눌리지 않고 멈추면 눌린다', (tester) async {
    final tapped = <_Page>[];
    await tester.pumpWidget(_switcher(_Page.ride, onTap: tapped.add));
    await tester.pumpWidget(_switcher(_Page.camera, onTap: tapped.add));
    await tester.pump(half);
    await tester.tapAt(const Offset(100, 5));
    await tester.tapAt(const Offset(500, 5));
    expect(tapped, isEmpty);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(500, 5));
    expect(tapped, [_Page.camera]);
  });

  testWidgets('화면 읽기는 나가는 화면을 건너뛴다', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_switcher(_Page.ride));
    await tester.pumpWidget(_switcher(_Page.camera));
    await tester.pump(half);
    expect(find.semantics.byLabel('ride'), findsNothing);
    expect(find.semantics.byLabel('camera'), findsOne);
    semantics.dispose();
  });

  testWidgets('동작 줄이기를 켜면 밀지 않는다', (tester) async {
    await tester.pumpWidget(_switcher(_Page.ride, still: true));
    await tester.pumpWidget(_switcher(_Page.camera, still: true));
    await tester.pump(half);
    expect(tester.getTopLeft(find.text('camera')).dx, 0);
    expect(tester.getTopLeft(find.text('ride')).dx, 0);
  });

  testWidgets(
    '아이폰에서는 가장자리를 밀어 돌아가고 화면이 손가락을 따라온다',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: const Scaffold(body: Text('ride')),
        ),
      );
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('report')),
            ),
          )
          .ignore();
      await tester.pumpAndSettle();
      final finger = await tester.startGesture(const Offset(5, 300));
      await finger.moveBy(const Offset(30, 0));
      await tester.pump();
      final from = tester.getTopLeft(find.text('report')).dx;
      await finger.moveBy(const Offset(200, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.text('report')).dx - from, closeTo(200, 1));
      await finger.moveBy(const Offset(400, 0));
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.text('report'), findsNothing);
      expect(tester.getTopLeft(find.text('ride')).dx, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
