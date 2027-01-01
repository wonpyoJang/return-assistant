import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

import 'screens.dart';

class _Camera extends StatefulWidget {
  const _Camera(this.onCreate);
  final VoidCallback onCreate;

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  @override
  void initState() {
    super.initState();
    widget.onCreate();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

void main() {
  void resize(WidgetTester tester, Size size) {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget shooting({VoidCallback? onCreate, VoidCallback? onShoot}) => app(
    ColoredBox(
      color: DesignColors.camera,
      child: ShootingLayout(
        title: '반납 사진 촬영',
        backLabel: '계속 타기',
        onBack: () {},
        viewfinder: _Camera(onCreate ?? () {}),
        timeLeft: '20초 남음',
        shootLabel: '촬영',
        onShoot: onShoot ?? () {},
        tip: '자전거와 둘레가 모두 보이게 찍어 주세요.',
        tipBadge: 'TIP!',
      ),
    ),
  );

  for (final size in const [
    Size(750, 832),
    Size(904, 640),
    Size(640, 904),
    Size(834, 1194),
    Size(750, 400),
    Size(700, 450),
  ]) {
    testWidgets('$size에서 셔터는 오른쪽 끝에 있고 그림을 가리지 않는다', (tester) async {
      resize(tester, size);
      var shots = 0;
      await tester.pumpWidget(shooting(onShoot: () => shots++));
      final shutter = tester.getRect(find.byType(Shutter));
      expect(shutter.center.dx, size.width - 60);
      expect(shutter.center.dy, closeTo(size.height * 0.6, 0.1));
      final picture = tester.getRect(find.byType(_Camera));
      expect(picture.overlaps(shutter), isFalse);
      expect(
        tester.getRect(find.textContaining('둘레')).right < shutter.left,
        true,
      );

      await tester.tap(find.byType(Shutter));
      expect(shots, 1);
    });
  }

  testWidgets('낮은 창에서도 셔터와 뒤로 가기가 그림을 가리지 않는다', (tester) async {
    resize(tester, const Size(360, 398));
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(shooting());
    final picture = tester.getRect(find.byType(_Camera));
    expect(picture.height, greaterThan(360));
    for (final button in [find.byType(Shutter), find.byTooltip('계속 타기')]) {
      expect(picture.overlaps(tester.getRect(button)), isFalse);
    }
    expect(find.bySemanticsLabel(RegExp('둘레가 모두')), findsOne);
    handle.dispose();
  });

  for (final locale in const [Locale('ko'), Locale('en')]) {
    testWidgets('$locale: 낮은 창에서도 옮겨 달라는 말과 두 버튼이 다 보인다', (tester) async {
      resize(tester, const Size(360, 398));
      await tester.pumpWidget(
        app(
          view(const NeedsMove(ParkingIssue.tactilePaving, canSkip: true)),
          locale: locale,
        ),
      );
      await settleScreen(tester);
      final l10n = lookupAppLocalizations(locale);
      final button = tester.getRect(find.byType(MainButton));
      final words = find.descendant(
        of: find.byType(Popup),
        matching: find.text(l10n.issuePaused(ParkingIssue.tactilePaving)),
      );
      expect(tester.getRect(words).bottom, lessThanOrEqualTo(button.top));
      expect(tester.getRect(find.byType(QuietButton)).bottom, lessThan(398));
    });
  }

  testWidgets('휴대폰에서는 셔터가 그림 아래 가운데에 있다', (tester) async {
    resize(tester, const Size(393, 852));
    await tester.pumpWidget(shooting());
    final shutter = tester.getRect(find.byType(Shutter));
    expect(shutter.center.dx, 393 / 2);
    final picture = tester.getRect(find.byType(_Camera));
    expect(picture.contains(shutter.bottomCenter), isTrue);
  });

  testWidgets('찍다가 접거나 펴도 카메라 그림을 새로 만들지 않는다', (tester) async {
    var created = 0;
    final screen = shooting(onCreate: () => created++);
    for (final size in const [
      Size(360, 760),
      Size(750, 832),
      Size(360, 398),
      Size(360, 760),
    ]) {
      resize(tester, size);
      await tester.pumpWidget(screen);
      await tester.pump();
    }
    expect(created, 1);
  });

  testWidgets(
    '뒤로 그림은 그 휴대폰에서 쓰는 모양이다',
    (tester) async {
      resize(tester, const Size(393, 852));
      await tester.pumpWidget(shooting());
      final platform = Theme.of(tester.element(find.byType(Shutter))).platform;
      final shape = kIsWeb || platform == TargetPlatform.android
          ? Icons.arrow_back
          : Icons.arrow_back_ios_new_rounded;
      expect(find.byIcon(shape), findsOne);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
}
