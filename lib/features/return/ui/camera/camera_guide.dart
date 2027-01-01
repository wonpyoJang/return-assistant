import 'dart:math';

import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';

import '../labels.dart';

class CameraGuide extends StatelessWidget {
  const CameraGuide({required this.onClose, required this.onCancel, super.key});
  final VoidCallback onClose;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final large = isLargeText(context);
    final short = isShortWindow(context);
    final flat = isHalfFoldedFlat(context);
    // 책상에 세우면 카메라 그림이 위 칸에만 있어 모서리가 그 밖을 가리킨다.
    final corners = !large && !short && !flat;
    // 뒤에 카메라가 비치지 않으면 X가 촬영을 그만두는 것으로 보인다.
    final opaque = large || short || flat;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2.4,
      child: ColoredBox(
        // 글이 뒤의 시간이나 도움말과 겹치면 읽히지 않는다.
        color: opaque ? DesignColors.camera : DesignColors.scrimStrong,
        child: _Area(
          corners: corners,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: IntrinsicHeight(
                        child: Column(
                          children: [
                            if (!large) ...[
                              const SmallBadge(
                                'TIP!',
                                look: BadgeLook.brightTip,
                              ),
                              const SizedBox(height: 14),
                            ],
                            Semantics(
                              liveRegion: true,
                              child: Text.rich(
                                TextSpan(
                                  text:
                                      '${keepWords(context, l10n.guideTitle)}\n',
                                  semanticsLabel: '${l10n.guideTitle}\n',
                                  children: [
                                    TextSpan(
                                      text: keepWords(context, l10n.guideBody),
                                      semanticsLabel: l10n.guideBody,
                                      style: texts.bodyMedium?.copyWith(
                                        color: DesignColors.onCamera,
                                        height: 1.6,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                                style: texts.titleLarge?.copyWith(
                                  color: DesignColors.onCamera,
                                  height: 1.35,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (corners && !isWideWindow(context))
                              const Expanded(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 42),
                                  child: CustomPaint(
                                    painter: _CornersPainter(),
                                    size: Size.infinite,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // X만으로는 닫으면 촬영이 시작된다는 것을 알기 어렵다.
              if (opaque) ...[
                MainButton(
                  l10n.guideButton,
                  on: ButtonGround.camera,
                  onPressed: onClose,
                ),
                const SizedBox(height: 12),
              ],
              QuietButton(
                l10n.keepRidingButton,
                on: ButtonGround.camera,
                onPressed: onCancel,
              ),
              if (!opaque) ...[
                const SizedBox(height: 16),
                IconButton(
                  tooltip: l10n.guideButton,
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(56),
                    backgroundColor: DesignColors.control,
                    foregroundColor: DesignColors.onCamera,
                  ),
                  onPressed: onClose,
                  icon: const Icon(Icons.close, size: 26),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 넓은 창에서는 안내를 카메라 그림 위에 모은다. 화면에 맞춰 늘리면 모서리가
/// 찍히지 않는 곳까지 가리킨다.
class _Area extends StatelessWidget {
  const _Area({required this.corners, required this.child});
  final bool corners;
  final Widget child;

  /// 사진은 16:9이다. 가로로 넓은 창이면 기기도 가로로 든 것으로 본다.
  static double _pictureWidth(BoxConstraints box) =>
      box.maxWidth > box.maxHeight
      ? min(box.maxWidth, box.maxHeight * 16 / 9)
      : max(360, box.maxHeight * 9 / 16);

  @override
  Widget build(BuildContext context) {
    if (!isWideWindow(context) && !isShortWindow(context)) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 44, 24, 32),
        child: child,
      );
    }
    // 큰 글자와 낮은 창은 그림 위에 모으면 버튼까지 들어가지 않는다.
    if (!corners) {
      return ReadingWidth(
        child: Padding(padding: const EdgeInsets.all(Space.s16), child: child),
      );
    }
    return Padding(
      padding: ShootingLayout.wideMargin(context),
      child: LayoutBuilder(
        builder: (context, box) => Center(
          child: Container(
            width: _pictureWidth(box),
            padding: const EdgeInsets.all(Space.s24),
            child: CustomPaint(
              painter: const _CornersPainter(),
              child: Padding(
                padding: const EdgeInsets.all(Space.s20),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 자전거를 어디에 맞출지 보여 주는 네 모서리.
class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 36.0;
    if (size.height < arm * 2) return;
    final paint = Paint()
      ..color = DesignColors.onCamera
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 7;
    final corner = Path()
      ..moveTo(0, arm)
      ..lineTo(0, 22)
      ..arcToPoint(const Offset(22, 0), radius: const Radius.circular(22))
      ..lineTo(arm, 0);
    for (final (x, y) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      canvas
        ..save()
        ..translate(x > 0 ? 0 : size.width, y > 0 ? 0 : size.height)
        ..scale(x, y)
        ..drawPath(corner, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => false;
}
