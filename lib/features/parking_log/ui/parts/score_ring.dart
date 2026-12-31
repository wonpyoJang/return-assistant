import 'dart:math';

import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../../domain/entity/parking_log.dart';
import '../labels.dart';

/// 내 주차 점수. 고리는 꾸밈이고 뜻은 글자가 전한다.
class ScoreRing extends StatelessWidget {
  const ScoreRing(this.log, {super.key});
  final ParkingLog log;

  static const _size = 150.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final score = log.myScore;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.s20),
        child: Column(
          children: [
            CustomPaint(
              painter: _Ring(
                share: (score ?? 0) / 100,
                color: colors.tertiary,
                ground: colors.tertiaryContainer,
              ),
              child: SizedBox.square(
                dimension: _size,
                child: Padding(
                  padding: const EdgeInsets.all(Space.s20),
                  child: Center(
                    // 고리의 크기는 그대로라 큰 글자는 안에 맞게 줄인다.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l10n.parkingScore(score),
                        style: DesignText.display,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Space.s12),
            WordText(
              score == null
                  ? l10n.parkingNoAverage
                  : l10n.parkingAverageOf(log.averagedScores.length),
              textAlign: TextAlign.center,
              style: DesignText.bodySm.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring({required this.share, required this.color, required this.ground});
  final double share;
  final Color color;
  final Color ground;

  static const _width = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(_width / 2);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _width;
    canvas.drawOval(box, pen..color = ground);
    if (share > 0) {
      canvas.drawArc(box, -pi / 2, 2 * pi * share, false, pen..color = color);
    }
  }

  @override
  bool shouldRepaint(_Ring old) =>
      share != old.share || color != old.color || ground != old.ground;
}
