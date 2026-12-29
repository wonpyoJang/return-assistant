import 'package:flutter/material.dart';
import 'package:return_assistant/core/pictures.dart';
import 'package:return_assistant/core/theme.dart';
import 'package:return_assistant/design/components/amount_row.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/notice.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../../application/return_state.dart';
import '../../domain/value_object/verdict.dart';
import '../labels.dart';
import 'judge_card.dart';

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
      child: MainButton(l10n.doneButton, onPressed: onDone),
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
                            // 배너를 닫은 뒤에도 무엇을 옮길지 볼 수 있게 남긴다.
                            Notice.card(
                              title: l10n.issueTitle(issue),
                              body: l10n.issueLate(issue),
                            )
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
                        AmountRow(
                          l10n.returnedFullFare,
                          l10n.fare(receipt.fullFare),
                        ),
                        const SizedBox(height: 10),
                        AmountRow(
                          l10n.returnedDiscount,
                          l10n.discountAmount(l10n.fare(receipt.discount)),
                          kind: AmountKind.discount,
                          membership: l10n.membershipName,
                        ),
                        const Divider(height: 36),
                      ],
                      AmountRow(
                        l10n.returnedTotal,
                        l10n.fare(receipt.fare),
                        kind: AmountKind.total,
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
                    style: DesignText.titleSm,
                  ),
                ],
              ),
              style: DesignText.bodySm.copyWith(color: DesignColors.onMember),
            ),
          ),
        ],
      ),
    );
  }
}
