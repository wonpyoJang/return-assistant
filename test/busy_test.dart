import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/camera/device_camera.dart';
import 'package:return_assistant/core/camera/viewfinder.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/ui/parts/busy_pictures.dart';

import 'screens.dart';

Widget _still(Widget child) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: true),
    child: child,
  ),
);

void main() {
  for (final (state, picture, title) in [
    (const Judging(), LookingPicture, '잘 세웠는지 보고 있어요'),
    (const Sending(), LockingPicture, '반납하고 있어요'),
  ]) {
    testWidgets('$title: 제목은 위에, 그림은 가운데쯤에 있다', (tester) async {
      tester.view
        ..physicalSize = const Size(402, 874)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(view(state), locale: const Locale('ko')));
      expect(tester.getTopLeft(find.text(title)).dy, 72);
      expect(tester.getCenter(find.byType(picture)).dy, closeTo(437, 60));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('$title: 움직이고, 동작 줄이기를 켜면 멈춘다', (tester) async {
      await tester.pumpWidget(app(view(state)));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpWidget(app(_still(view(state))));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('카메라를 켜는 동안의 표시가 검은 바탕에서 보인다', (tester) async {
    await tester.pumpWidget(app(const Viewfinder(CameraOpening())));
    final spinner = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(spinner.color, DesignColors.onCamera);
    await tester.pumpWidget(const SizedBox());
  });
}
