import 'package:flutter/material.dart';
import 'package:return_assistant/core/pictures.dart';

import '../../domain/value_object/decision.dart';
import '../labels.dart';
import '../../../../design/tokens/shape.dart';

/// 이 칸에만 쓰는 밤하늘 색. 밝기와 상관없이 늘 어둡다.
abstract final class _Night {
  static const sky = Color(0xFF05070D);
  static const glow = Color(0xFF123C86);
  static const quiet = Color(0xFFB9BDC6);
  static const highlight = Color(0xFF9AD5FF);
  static const footer = Color(0xFF93D3FD);
}

/// 원본의 광고 자리에 AI가 사진을 보고 내린 결과를 둔다.
class JudgeCard extends StatelessWidget {
  const JudgeCard(this.review, {super.key});
  final ReviewReason? review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final review = this.review;
    final (title, highlight, footer) = review == null
        ? (l10n.judgedTitle, l10n.judgedHighlight, l10n.judgedFooter)
        : (l10n.reviewTitle, l10n.reviewHighlight, l10n.reviewReason(review));
    final textScaler = MediaQuery.textScalerOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Corner.lg),
      child: ColoredBox(
        color: _Night.sky,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.65, 0.1),
                  radius: 0.9,
                  colors: [_Night.glow, _Night.sky],
                ),
              ),
              child: LayoutBuilder(
                builder: (context, card) => Stack(
                  children: [
                    Positioned(
                      right: 14,
                      bottom: 8,
                      child: ReturnedBike(
                        needsReview: review != null,
                        faint: card.maxWidth < 330 || textScaler.scale(10) > 13,
                      ),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: 157,
                        minWidth: double.infinity,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(28, 22, 28, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.judgeCardLabel,
                              style: const TextStyle(
                                color: _Night.quiet,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text.rich(
                              TextSpan(
                                text: '$title\n',
                                children: [
                                  TextSpan(
                                    text: highlight,
                                    style: const TextStyle(
                                      color: _Night.highlight,
                                    ),
                                  ),
                                ],
                              ),
                              textScaler: textScaler.clamp(maxScaleFactor: 2),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 23,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              color: _Night.footer,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
              child: Text(
                footer,
                style: const TextStyle(
                  color: _Night.sky,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
