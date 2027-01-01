import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';

import '../../domain/value_object/fare_rule.dart';
import '../../domain/value_object/receipt.dart';
import '../labels.dart';

class FareSheet extends StatelessWidget {
  const FareSheet({
    required this.rule,
    required this.estimate,
    this.belowTotal,
    super.key,
  });

  final FareRule rule;
  final Receipt estimate;

  /// 낮은 창에서 예상 요금 바로 아래에 둘 것.
  final Widget? belowTotal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final quiet = texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    const round = BorderRadius.vertical(top: Radius.circular(Corner.lg));
    final short = isShortWindow(context);
    final totalFirst = isLargeText(context) || short;
    // 좁혀서 다음 줄이 조금 보여야 아래에 더 있는 줄 안다.
    final gap = short ? 16.0 : 34.0;
    final total = AmountRow(
      l10n.ridingEstimatedFare,
      l10n.fare(estimate.fare),
      kind: AmountKind.total,
    );
    final details = Padding(
      padding: EdgeInsets.fromLTRB(24, short ? 8 : 24, 24, 8),
      child: Column(
        children: [
          if (totalFirst) ...[
            total,
            if (belowTotal case final below? when short) ...[
              const SizedBox(height: 8),
              below,
            ],
            Divider(height: gap),
          ],
          EndsRow(
            start: Text.rich(
              TextSpan(
                children: [
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Icon(
                      Icons.bolt,
                      size: 30,
                      color: DesignColors.warning,
                    ),
                  ),
                  TextSpan(
                    text: ' ${keepWords(context, l10n.ridingPowerAssist)}  ',
                    semanticsLabel: l10n.ridingPowerAssist,
                  ),
                  TextSpan(text: l10n.ridingSpeed, style: quiet),
                ],
              ),
              style: texts.titleMedium,
            ),
            end: SmallBadge(l10n.ridingPerMinute(l10n.fare(rule.perMinute))),
          ),
          Divider(height: gap),
          AmountRow(l10n.ridingPayment, l10n.ridingPaymentCard, arrow: true),
          if (estimate.discount > 0) ...[
            const SizedBox(height: 16),
            AmountRow(
              l10n.ridingDiscount,
              l10n.discountAmount(l10n.fare(estimate.discount)),
              kind: AmountKind.discount,
              membership: l10n.membershipName,
              arrow: true,
            ),
            if (rule.flatStart case final flat?)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 22),
                  child: WordText(
                    l10n.membershipDetail(flat.minutes, l10n.fare(flat.fare)),
                    style: texts.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
          if (!totalFirst) ...[const Divider(height: 34), total],
        ],
      ),
    );
    // 할인은 아래 줄에도 있어, 낮은 창에서는 멤버십 띠를 뺀다.
    if (short) return ReadingWidth(child: details);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: DesignColors.member,
        borderRadius: round,
      ),
      child: Column(
        children: [
          if (rule.flatStart case final flat?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  SmallBadge(l10n.membershipName, look: BadgeLook.member),
                  WordText(
                    l10n.membershipApplied(flat.minutes, l10n.fare(flat.fare)),
                    style: texts.labelLarge?.copyWith(
                      color: DesignColors.onMember,
                    ),
                  ),
                ],
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: round,
            ),
            child: ReadingWidth(child: details),
          ),
        ],
      ),
    );
  }
}
