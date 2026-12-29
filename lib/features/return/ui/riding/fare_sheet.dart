import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/value_object/fare_rule.dart';
import '../../domain/value_object/receipt.dart';
import '../labels.dart';
import '../parts/ends_row.dart';
import '../parts/membership.dart';
import '../../../../design/tokens/shape.dart';

class FareSheet extends StatelessWidget {
  const FareSheet({
    required this.rule,
    required this.estimate,
    required this.button,
    super.key,
  });

  final FareRule rule;
  final Receipt estimate;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final quiet = texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final value = texts.bodyLarge?.copyWith(height: 1.2);
    const round = BorderRadius.vertical(top: Radius.circular(Corner.lg));
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: HostColors.membership,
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
                  const MembershipBadge(),
                  Text(
                    l10n.membershipApplied(flat.minutes, l10n.fare(flat.fare)),
                    style: const TextStyle(
                      color: HostColors.onMembership,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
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
                      EndsRow(
                        start: Text.rich(
                          TextSpan(
                            children: [
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(
                                  Icons.bolt,
                                  size: 30,
                                  color: HostColors.bolt,
                                ),
                              ),
                              TextSpan(text: ' ${l10n.ridingPowerAssist}  '),
                              TextSpan(text: l10n.ridingSpeed, style: quiet),
                            ],
                          ),
                          style: texts.titleMedium,
                        ),
                        end: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: ShapeDecoration(
                            color: colors.surfaceContainerLow,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            l10n.ridingPerMinute(l10n.fare(rule.perMinute)),
                            style: texts.bodyMedium,
                          ),
                        ),
                      ),
                      const Divider(height: 34),
                      EndsRow(
                        start: Text(l10n.ridingPayment, style: quiet),
                        end: _More(Text(l10n.ridingPaymentCard, style: value)),
                      ),
                      if (estimate.discount > 0) ...[
                        const SizedBox(height: 16),
                        EndsRow(
                          start: DiscountLabel(l10n.ridingDiscount),
                          end: _More(
                            Text(
                              l10n.discountAmount(l10n.fare(estimate.discount)),
                              style: discountStyle(context),
                            ),
                          ),
                        ),
                        if (rule.flatStart case final flat?)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 22),
                              child: Text(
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
                      const Divider(height: 34),
                      EndsRow(
                        start: Text(
                          l10n.ridingEstimatedFare,
                          style: texts.titleMedium,
                        ),
                        end: Text(
                          l10n.fare(estimate.fare),
                          style: texts.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                ?button,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 원본처럼 화살표를 붙이지만 눌리지는 않는다.
class _More extends StatelessWidget {
  const _More(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: child),
        const SizedBox(width: 4),
        Icon(
          Icons.chevron_right,
          size: 18,
          color: Theme.of(context).colorScheme.outline,
        ),
      ],
    );
  }
}
