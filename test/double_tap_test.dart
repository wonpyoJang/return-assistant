import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';
import 'package:return_assistant/features/fault_report/ui/fault_report_view.dart';
import 'package:return_assistant/features/fault_report/ui/shooting/fault_camera.dart';
import 'package:return_assistant/features/return/ui/camera/phone_camera.dart';

import 'demo.dart';
import 'korean_app.dart';
import 'mock_camera.dart';

/// 화면이 바뀌기 전에 같은 곳을 한 번 더 누른다.
Future<void> tapTwice(WidgetTester tester, Finder button) async {
  final at = tester.getCenter(button.hitTestable());
  await tester.tapAt(at);
  await tester.tapAt(at);
}

void main() {
  testWidgets('셔터를 연달아 눌러도 찍은 사진으로 한 번만 반납한다', (tester) async {
    final calls = <String>[];
    mockCamera(tester, calls, () async => '/tmp/a.jpg');
    final sent = <String?>[];
    await tester.pumpWidget(
      koreanApp(
        Scaffold(
          body: PhoneCamera(
            step: (
              secondsLeft: 20,
              covered: false,
              onPhoto: (photo) => sent.add(photo.path),
              onCloseGuide: () {},
              onCancel: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapTwice(tester, find.byTooltip('사진 찍기'));
    await tester.pumpAndSettle();
    expect(sent, ['/tmp/a.jpg']);
    expect(calls.where((call) => call == 'takePicture'), hasLength(1));
  });

  testWidgets('신고 사진의 셔터를 연달아 눌러도 찍은 사진을 붙인다', (tester) async {
    mockCamera(tester, [], () async => '/tmp/a.jpg');
    final sent = <String>[];
    await tester.pumpWidget(
      koreanApp(
        Scaffold(body: FaultCamera(step: (onPhoto: sent.add, onClose: () {}))),
      ),
    );
    await tester.pumpAndSettle();
    await tapTwice(tester, find.byTooltip('사진 찍기'));
    await tester.pumpAndSettle();
    expect(sent, ['/tmp/a.jpg']);
    expect(find.byTooltip('사진 찍기'), findsOneWidget);
  });

  testWidgets('고장 신고를 연달아 눌러도 하나만 뜬다', (tester) async {
    final demo = Demo();
    await demo.open(tester);
    await tapTwice(tester, find.text('고장 신고'));
    await demo.settle(tester);
    expect(find.byType(FaultReportView, skipOffstage: false), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('신고 닫기를 연달아 눌러도 주행 화면은 남는다', (tester) async {
    final demo = Demo();
    await demo.open(tester);
    await demo.tap(tester, '고장 신고');
    await tapTwice(tester, find.byType(BackButton));
    await demo.settle(tester);
    expect(tester.takeException(), isNull);
    expect(demo.place, AppPaths.ride);
    expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('닫지 않고 사라진 신고도 다시 열 수 있다', (tester) async {
    final demo = Demo();
    await demo.open(tester);
    await demo.tap(tester, '고장 신고');
    await demo.tap(tester, '새로 타기');
    expect(find.byType(FaultReportView), findsNothing);
    await demo.tap(tester, '고장 신고');
    expect(find.byType(FaultReportView), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
