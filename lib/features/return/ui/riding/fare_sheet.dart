import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import '../../domain/value_object/fare_rule.dart';
import '../../domain/value_object/receipt.dart';
import '../labels.dart';
import '../../../../design/tokens/shape.dart';
import '../../../../design/components/amount_row.dart';
import '../../../../design/components/ends_row.dart';
import '../../../../design/components/small_badge.dart';

class FareSheet extends StatelessWidget {
  const FareSheet({required this.rule, required this.estimate, super.key});

  final FareRule rule;
  final Receipt estimate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final quiet = texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    const round = BorderRadius.vertical(top: Radius.circular(Corner.lg));
    final large = isLargeText(context);
    final total = AmountRow(
      l10n.ridingEstimatedFare,
      l10n.fare(estimate.fare),
      kind: AmountKind.total,
    );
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
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    children: [
                      if (large) ...[total, const Divider(height: 34)],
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
                                text:
                                    ' ${keepWords(context, l10n.ridingPowerAssist)}  ',
                                semanticsLabel: l10n.ridingPowerAssist,
                              ),
                              TextSpan(text: l10n.ridingSpeed, style: quiet),
                            ],
                          ),
                          style: texts.titleMedium,
                        ),
                        end: SmallBadge(
                          l10n.ridingPerMinute(l10n.fare(rule.perMinute)),
                        ),
                      ),
                      const Divider(height: 34),
                      AmountRow(
                        l10n.ridingPayment,
                        l10n.ridingPaymentCard,
                        arrow: true,
                      ),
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
                                l10n.membershipDetail(
                                  flat.minutes,
                                  l10n.fare(flat.fare),
                                ),
                                style: texts.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                      ],
                      if (!large) ...[const Divider(height: 34), total],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
