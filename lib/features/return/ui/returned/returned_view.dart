import 'package:flutter/material.dart';
import 'package:return_assistant/core/pictures.dart';
import 'package:return_assistant/core/theme.dart';

import '../../application/return_state.dart';
import '../../domain/value_object/verdict.dart';
import '../labels.dart';
import '../parts/ends_row.dart';
import '../parts/membership.dart';
import 'judge_card.dart';
import 'late_card.dart';
import '../../../../design/tokens/shape.dart';

class ReturnedView extends StatelessWidget {
  const ReturnedView({
    required this.state,
    required this.onDone,
    this.lateIssue,
    super.key,
  });
  final Returned state;
  final ParkingIssue? lateIssue;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final receipt = state.receipt;
    final pinned = pinsActions(context);
    final done = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: FilledButton(
        onPressed: onDone,
        child: Text(l10n.doneButton, textAlign: TextAlign.center),
      ),
    );
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 10),
                  child: IconButton(
                    tooltip: l10n.closeButton,
                    color: colors.onSurfaceVariant,
                    onPressed: onDone,
                    icon: const Icon(Icons.close, size: 22),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: MergeSemantics(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.returnedTitle,
                            style: texts.headlineMedium,
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 2),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.returnedRide(receipt.minutes),
                            style: texts.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (lateIssue case final issue?)
                            LateCard(issue)
                          else ...[
                            JudgeCard(state.review),
                            if (state.mayNotify) ...[
                              const SizedBox(height: 16),
                              const _MayNotify(),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
                  child: Column(
                    children: [
                      if (receipt.discount > 0) ...[
                        EndsRow(
                          start: Text(
                            l10n.returnedFullFare,
                            style: texts.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          end: Text(
                            l10n.fare(receipt.fullFare),
                            style: texts.titleMedium,
                          ),
                        ),
                        const SizedBox(height: 10),
                        EndsRow(
                          start: DiscountLabel(l10n.returnedDiscount),
                          end: Text(
                            l10n.discountAmount(l10n.fare(receipt.discount)),
                            style: discountStyle(context),
                          ),
                        ),
                        const Divider(height: 36),
                      ],
                      EndsRow(
                        start: Text(
                          l10n.returnedTotal,
                          style: texts.titleMedium,
                        ),
                        end: Text(
                          l10n.fare(receipt.fare),
                          style: texts.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                if (receipt.discount > 0) _Saved(receipt.discount),
                if (!pinned) done,
              ],
            ),
          ),
        ),
        if (pinned) done,
      ],
    );
  }
}

class _MayNotify extends StatelessWidget {
  const _MayNotify();

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Corner.sm),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.notifications_active, color: HostColors.bolt),
          Expanded(
            child: Text(
              AppLocalizations.of(context).returnedMayNotify,
              style: texts.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// 원본의 가입 권유 자리. 재촉하지 않고 이번에 아낀 금액만 알린다.
class _Saved extends StatelessWidget {
  const _Saved(this.discount);
  final int discount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      color: HostColors.badge,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        spacing: 14,
        children: [
          const PiggyBank(),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${l10n.savedLabel}\n',
                children: [
                  TextSpan(
                    text: l10n.savedAmount(l10n.fare(discount)),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              style: const TextStyle(
                color: HostColors.onSaved,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
