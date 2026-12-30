import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/landing.dart';
import 'package:return_assistant/app/launch.dart';
import 'package:return_assistant/design/components/popup.dart';
import 'package:return_assistant/features/return/domain/entity/return_draft.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';

import 'demo.dart';

const _link = '/b/A1234';
const _ride = '이 자전거 타기';

void main() {
  late Demo demo;
  setUp(() => demo = Demo());

  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  Future<void> finishReturn(WidgetTester tester) async {
    await demo.tap(tester, '주행 종료하기');
    await tester.tap(find.byTooltip('안내 닫고 촬영하기'));
    await demo.settle(tester);
    await tester.tap(find.byTooltip('사진 찍기'));
    for (var i = 0; i < 3; i++) {
      await demo.settle(tester);
    }
    expect(find.textContaining('반납 완료'), findsOneWidget);
  }

  testWidgets('꺼져 있던 앱을 링크로 켜면 자전거를 확인하고, 눌러야 새로 탄다', (tester) async {
    await demo.open(tester, link: _link);
    expect(find.text('A1234'), findsOneWidget);
    await demo.tap(tester, _ride);
    expect(demo.place, AppPaths.ride);
    expect(find.text('1분 이용 중'), findsOneWidget);
    expect(find.text('0.1km 주행 중'), findsOneWidget);
    await close(tester);
  });

  testWidgets('통신이 끊겨 확인하지 못해도 돌아오면 저절로 확인한다', (tester) async {
    demo.server.network = Network.offline;
    await demo.open(tester, link: _link);
    await demo.settle(tester);
    expect(find.text('다시 확인하기'), findsOneWidget);
    demo.server.network = Network.normal;
    await demo.settle(tester);
    await demo.settle(tester);
    expect(find.text(_ride), findsOneWidget);
    await close(tester);
  });

  testWidgets('확인을 닫으면 타지 않은 채로 다음 링크를 받는다', (tester) async {
    await demo.open(tester, link: '/b/A1230');
    expect(find.textContaining('탈 수 없는'), findsOneWidget);
    await demo.tap(tester, '확인');
    expect(find.textContaining('QR을 찍어 주세요'), findsOneWidget);
    expect(demo.place, AppPaths.scan);
    await demo.link(tester, _link);
    expect(find.text(_ride), findsOneWidget);
    await close(tester);
  });

  testWidgets('타는 중에 찍으면 하던 주행을 두고 먼저 반납하라고 한 번만 알린다', (tester) async {
    await demo.open(tester);
    final startedAt = demo.server.rideStartedAt;
    await demo.link(tester, _link);
    await demo.link(tester, _link);
    expect(find.byType(Popup), findsOneWidget);
    expect(demo.place, AppPaths.ride);
    await demo.tap(tester, '계속 타기');
    expect(find.byType(Popup), findsNothing);
    expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
    expect(demo.server.rideStartedAt, startedAt);
    await demo.link(tester, _link);
    expect(find.byType(Popup), findsOneWidget, reason: '닫은 뒤에는 다시 알린다');
    await close(tester);
  });

  testWidgets('타는 중에는 자전거가 없는 화면으로도 넘어가지 않는다', (tester) async {
    await demo.open(tester);
    await demo.link(tester, AppPaths.scan);
    expect(find.byType(Popup), findsOneWidget);
    expect(demo.place, AppPaths.ride);
    await close(tester);
  });

  for (final link in [AppPaths.faultReport, '/none']) {
    testWidgets('$link: 밖에서 열 수 없는 주소로 켜면 주행 화면이 뜬다', (tester) async {
      await demo.open(tester, link: link);
      expect(demo.place, AppPaths.ride);
      expect(find.text('주행 종료하기').hitTestable(), findsOneWidget);
      await close(tester);
    });
  }

  for (final link in [AppPaths.ride, AppPaths.faultReport, '/none']) {
    testWidgets('$link: 고장 신고를 쓰는 중에 와도 쓰던 것을 잃지 않는다', (tester) async {
      await demo.open(tester);
      await demo.tap(tester, '고장 신고');
      await demo.tap(tester, '페달·체인');
      await demo.link(tester, link);
      await demo.tap(tester, '신고하기');
      expect(find.text('신고했어요'), findsOneWidget);
      await close(tester);
    });
  }

  testWidgets('고장 신고를 쓰는 중에 찍어도 쓰던 것을 잃지 않는다', (tester) async {
    await demo.open(tester);
    await demo.tap(tester, '고장 신고');
    await demo.tap(tester, '페달·체인');
    await demo.link(tester, _link);
    await demo.tap(tester, '계속 타기');
    await demo.tap(tester, '신고하기');
    expect(find.text('신고했어요'), findsOneWidget);
    expect(demo.faults.reports, hasLength(1));
    await close(tester);
  });

  testWidgets('반납하는 중에 찍으면 시간이 흐르는 화면을 가리지 않는다', (tester) async {
    await demo.open(tester);
    await demo.tap(tester, '주행 종료하기');
    await demo.link(tester, _link);
    expect(find.byType(Popup), findsNothing);
    expect(find.text('반납 사진 촬영'), findsOneWidget);
    expect(demo.place, AppPaths.ride);
    await close(tester);
  });

  testWidgets('반납을 끝냈으면 바로 확인하고 새 주행으로 요금을 센다', (tester) async {
    await demo.open(tester);
    await finishReturn(tester);
    await demo.link(tester, _link);
    await demo.tap(tester, _ride);
    expect(find.text('1분 이용 중'), findsOneWidget);
    await finishReturn(tester);
    expect(demo.server.charges, 1);
    await close(tester);
  });

  testWidgets('끝내지 못한 반납이 있으면 링크로 켜도 반납부터 끝낸다', (tester) async {
    demo.server.network = Network.offline;
    await demo.drafts.save(
      ReturnDraft(
        returnId: 'r',
        pressedAt: DateTime.now(),
        step: DraftStep.sending,
      ),
    );
    await demo.open(tester, link: _link);
    expect(demo.place, AppPaths.ride);
    expect(find.text(_ride), findsNothing);
    demo.server.network = Network.normal;
    for (var i = 0; i < 5; i++) {
      await demo.settle(tester);
    }
    expect(find.textContaining('반납 완료'), findsOneWidget);
    await close(tester);
  });

  testWidgets('다음 자전거를 고르는 동안 온 늦은 답도 한 번 알린다', (tester) async {
    await demo.open(tester);
    await demo.tap(tester, '점자블록 위');
    await demo.tap(tester, '10초 걸림');
    await demo.tap(tester, '주행 종료하기');
    await tester.tap(find.byTooltip('안내 닫고 촬영하기'));
    await demo.settle(tester);
    await tester.tap(find.byTooltip('사진 찍기'));
    for (var i = 0; i < 6; i++) {
      await demo.settle(tester);
    }
    await demo.link(tester, _link);
    expect(find.text('점자블록을 막고 있어요'), findsNothing);
    for (var i = 0; i < 6; i++) {
      await demo.settle(tester);
    }
    expect(find.text('점자블록을 막고 있어요'), findsOneWidget);
    await demo.tap(tester, '확인했어요');
    await tester.tap(find.byType(CloseButton));
    await demo.settle(tester);
    expect(find.text('점자블록을 막고 있어요'), findsNothing);
    await close(tester);
  });

  testWidgets('조작판에서 앱을 끄고 QR을 찍으면 그 자전거로 켜진다', (tester) async {
    await demo.open(tester);
    await demo.tap(tester, '앱 끄기');
    await demo.tap(tester, '다른 자전거의 QR 찍기');
    expect(find.text(_ride), findsOneWidget);
    await close(tester);
  });

  group('아이폰처럼 첫 화면이 뜬 뒤에 링크가 오면', () {
    const link = 'https://return-judge.vercel.app$_link';
    setUp(() => demo = Demo(launch: Launch()));

    testWidgets('앱을 켠 링크로 보고 자전거를 확인한다', (tester) async {
      await demo.open(tester);
      await demo.link(tester, link);
      expect(find.byType(Popup), findsNothing);
      expect(find.text(_ride), findsOneWidget);
      await close(tester);
    });

    testWidgets('뒤에 있다가 돌아온 앱이면 하던 주행이 먼저다', (tester) async {
      await demo.open(tester);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await demo.link(tester, link);
      expect(find.byType(Popup), findsOneWidget);
      expect(demo.place, AppPaths.ride);
      await close(tester);
    });

    testWidgets('이어 가는 반납이 있으면 그 반납이 먼저다', (tester) async {
      await demo.open(tester);
      await demo.tap(tester, '주행 종료하기');
      await demo.link(tester, link);
      expect(find.text('반납 사진 촬영'), findsOneWidget);
      await close(tester);
    });
  });
}
