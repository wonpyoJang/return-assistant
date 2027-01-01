import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/app/return_first.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';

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

/// 책상에 세운 플립과 책처럼 편 폴드. 크기는 공개된 해상도로 어림했다.
const _desk = (size: Size(412, 1004), fold: Rect.fromLTWH(0, 502, 412, 0));
const _book = (size: Size(750, 832), fold: Rect.fromLTWH(375, 0, 0, 832));

/// 글자가 크면 낱말로 나뉘어 글로는 찾지 못한다.
final _tip = find.byWidgetPredicate(
  (widget) => widget is WordText && widget.text.contains('둘레'),
);

void main() {
  void open(
    WidgetTester tester,
    ({Size size, Rect fold}) phone, {
    DisplayFeatureState state = DisplayFeatureState.postureHalfOpened,
  }) {
    tester.view
      ..physicalSize = phone.size
      ..devicePixelRatio = 1
      ..displayFeatures = [
        DisplayFeature(
          bounds: phone.fold,
          type: DisplayFeatureType.fold,
          state: state,
        ),
      ];
    addTearDown(tester.view.reset);
  }

  Widget shooting({VoidCallback? onCreate, double textScale = 1}) => app(
    ColoredBox(
      color: DesignColors.camera,
      child: ShootingLayout(
        title: '반납 사진 촬영',
        backLabel: '계속 타기',
        onBack: () {},
        viewfinder: _Camera(onCreate ?? () {}),
        timeLeft: '20초 남음',
        shootLabel: '촬영',
        onShoot: () {},
        tip: '자전거와 둘레가 모두 보이게 찍어 주세요.',
        tipBadge: 'TIP!',
      ),
    ),
    textScale: textScale,
  );

  for (final scale in const [1.0, 2.0]) {
    testWidgets('책상에 세우면 그림은 위, 누를 것은 아래에 있다 (글자 $scale배)', (tester) async {
      open(tester, _desk);
      await tester.pumpWidget(shooting(textScale: scale));
      final fold = _desk.fold.top;
      expect(
        tester.getRect(find.byType(_Camera)).bottom,
        lessThanOrEqualTo(fold),
      );
      for (final part in [find.byType(Shutter), find.text('20초 남음'), _tip]) {
        expect(tester.getRect(part).top, greaterThanOrEqualTo(fold));
        expect(tester.getRect(part).bottom, lessThanOrEqualTo(1004));
      }
    });

    testWidgets('책처럼 펴면 그림은 왼쪽, 누를 것은 오른쪽에 있다 (글자 $scale배)', (tester) async {
      open(tester, _book);
      await tester.pumpWidget(shooting(textScale: scale));
      final fold = _book.fold.left;
      expect(
        tester.getRect(find.byType(_Camera)).right,
        lessThanOrEqualTo(fold),
      );
      final shutter = tester.getRect(find.byType(Shutter));
      expect(shutter.center.dx, 750 - 60);
      for (final part in [find.text('20초 남음'), _tip]) {
        final rect = tester.getRect(part);
        expect(rect.left, greaterThanOrEqualTo(fold));
        expect(rect.overlaps(shutter), isFalse);
      }
    });
  }

  testWidgets('상태 표시줄이 있어도 그림이 접힌 선을 넘지 않는다', (tester) async {
    open(tester, _desk);
    tester.view.padding = const FakeViewPadding(top: 40);
    await tester.pumpWidget(SafeArea(child: shooting()));
    expect(
      tester.getRect(find.byType(_Camera)).bottom,
      lessThanOrEqualTo(_desk.fold.top),
    );
    expect(
      tester.getRect(find.text('20초 남음')).top,
      greaterThanOrEqualTo(_desk.fold.top),
    );
  });

  testWidgets('접었다 펴도 카메라를 새로 만들지 않는다', (tester) async {
    var created = 0;
    for (final (phone, state) in [
      (_desk, DisplayFeatureState.postureFlat),
      (_desk, DisplayFeatureState.postureHalfOpened),
      (_book, DisplayFeatureState.postureHalfOpened),
      (_book, DisplayFeatureState.postureFlat),
    ]) {
      open(tester, phone, state: state);
      await tester.pumpWidget(shooting(onCreate: () => created++));
      await tester.pump();
    }
    expect(created, 1);
  });

  for (final (name, phone) in [('책상에 세우면', _desk), ('책처럼 펴면', _book)]) {
    testWidgets('$name 안내 창이 접힌 선에 걸리지 않는다', (tester) async {
      open(tester, phone);
      await tester.pumpWidget(
        app(
          Popup(
            picture: const Icon(Icons.warning),
            title: '점자블록을 막고 있어요',
            body: const ['점자블록 밖으로 옮겨 주세요.'],
            button: '옮겼어요, 다시 찍기',
            onPressed: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final part in [find.text('점자블록을 막고 있어요'), find.byType(MainButton)]) {
        final rect = tester.getRect(part);
        final after = phone == _desk ? rect.top : rect.left;
        final fold = phone == _desk ? phone.fold.top : phone.fold.left;
        expect(after, greaterThanOrEqualTo(fold));
      }
      expect(tester.getSize(find.byType(Popup)), phone.size);
    });
  }

  testWidgets('접힌 선이 화면 끝에 있으면 접지 않은 것처럼 그린다', (tester) async {
    for (final top in const [0.0, 60.0, 944.0, 1004.0]) {
      open(tester, (size: _desk.size, fold: Rect.fromLTWH(0, top, 412, 0)));
      await tester.pumpWidget(shooting());
      await tester.pump();
      final picture = tester.getRect(find.byType(_Camera));
      expect(picture.height, greaterThan(500), reason: '$top');
      expect(find.byType(Shutter).hitTestable(), findsOne, reason: '$top');
    }
  });

  for (final (name, phone) in [('책상에 세우면', _desk), ('책처럼 펴면', _book)]) {
    testWidgets('$name 먼저 반납하라는 창은 한 칸에, 바탕은 화면 전체에 있다', (tester) async {
      open(tester, phone);
      await tester.pumpWidget(
        app(
          withReturn(
            StillReturn(const Riding()),
            Builder(
              builder: (context) => TextButton(
                onPressed: () => tellToReturnFirst(context),
                child: const Text('열기'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
      final button = tester.getRect(find.byType(MainButton));
      if (phone == _desk) {
        expect(button.top, greaterThanOrEqualTo(phone.fold.top));
      } else {
        expect(button.left, greaterThanOrEqualTo(phone.fold.left));
      }
      final ground = find.byWidgetPredicate(
        (widget) => widget is ModalBarrier && widget.color != null,
      );
      expect(tester.getSize(ground), phone.size);
      expect(tester.widget<ModalBarrier>(ground).color, DesignColors.scrim);
    });
  }
}
