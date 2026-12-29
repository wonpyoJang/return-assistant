import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../labels.dart';
import 'camera_tip.dart';
import '../../../../design/components/buttons.dart';

class CameraGuide extends StatelessWidget {
  const CameraGuide({required this.onClose, required this.onCancel, super.key});
  final VoidCallback onClose;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final textScaler = cameraScaler(context);
    return ColoredBox(
      color: CameraColors.scrim,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 44, 24, 32),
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
                          const CameraTip(
                            color: CameraColors.chip,
                            textColor: CameraColors.onChip,
                          ),
                          const SizedBox(height: 14),
                          Semantics(
                            liveRegion: true,
                            child: Text.rich(
                              TextSpan(
                                text: '${l10n.guideTitle}\n',
                                children: [
                                  TextSpan(
                                    text: l10n.guideBody,
                                    style: texts.bodyMedium?.copyWith(
                                      color: CameraColors.onBackdrop,
                                      height: 1.6,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              textScaler: textScaler,
                              style: texts.titleLarge?.copyWith(
                                color: CameraColors.onBackdrop,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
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
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 2,
              child: QuietButton(
                l10n.keepRidingButton,
                on: ButtonGround.camera,
                onPressed: onCancel,
              ),
            ),
            const SizedBox(height: 16),
            IconButton(
              tooltip: l10n.guideButton,
              style: IconButton.styleFrom(
                fixedSize: const Size.square(56),
                backgroundColor: CameraColors.close,
                foregroundColor: CameraColors.onBackdrop,
              ),
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 26),
            ),
          ],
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
      ..color = CameraColors.onBackdrop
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
