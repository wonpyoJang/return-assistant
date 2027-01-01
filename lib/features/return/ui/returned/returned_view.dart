import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/return/ui/parts/pictures.dart';

import '../../application/state/return_state.dart';
import '../../domain/value_object/verdict.dart';
import '../labels.dart';
import 'parking_answer.dart';
import 'praise.dart';

class ReturnedView extends StatelessWidget {
  const ReturnedView({
    required this.state,
    required this.onDone,
    this.lateIssue,
    this.scoreBar,
    super.key,
  });
  final Returned state;
  final ParkingIssue? lateIssue;
  final Widget? scoreBar;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final receipt = state.receipt;
    // 낮은 창에서는 총 결제 금액까지 첫 화면에 보이게 줄을 아낀다.
    final short = isShortWindow(context) && pinsActions(context);
    final close = IconButton(
      tooltip: l10n.closeButton,
      color: colors.onSurfaceVariant,
      onPressed: onDone,
      icon: Icon(Icons.close, size: growingIcon(context, 22)),
    );
    final total = AmountRow(
      l10n.returnedTotal,
      l10n.fare(receipt.fare),
      kind: AmountKind.total,
    );
    return ActionsLayout(
      actions: [MainButton(l10n.doneButton, onPressed: onDone)],
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!short)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 10),
                  child: close,
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(20, short ? 18 : 0, 20, 0),
                child: MergeSemantics(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          // 같은 줄의 닫기 버튼을 비켜 둔다.
                          padding: EdgeInsets.symmetric(
                            horizontal: short ? 40 : 0,
                          ),
                          child: WordText(
                            l10n.returnedSummary(receipt.minutes),
                            textAlign: TextAlign.center,
                            style: texts.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (lateIssue case final issue?)
                          // 배너를 닫은 뒤에도 무엇을 옮길지 볼 수 있게 남긴다.
                          Notice.card(
                            title: l10n.issueTitle(issue),
                            body: l10n.issueLate(issue),
                          )
                        else
                          ParkingAnswer(state),
                      ],
                    ),
                  ),
                ),
              ),
              if (scoreBar case final scoreBar?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: scoreBar,
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(28, 20, 28, short ? 8 : 24),
                child: Column(
                  children: [
                    if (short) total,
                    if (receipt.discount > 0) ...[
                      if (short) const SizedBox(height: 14),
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
                      if (!short) const Divider(height: 36),
                    ],
                    if (!short) total,
                  ],
                ),
              ),
              if (isShortWindow(context) &&
                  lateIssue == null &&
                  ParkingAnswer.praises(state))
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Center(child: PraiseReasons()),
                ),
              if (receipt.discount > 0) _Saved(receipt.discount),
            ],
          ),
          if (short) Positioned(left: 4, top: 4, child: close),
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
    final saved = l10n.savedAmount(l10n.fare(discount));
    return Container(
      width: double.infinity,
      color: DesignColors.memberGround,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        spacing: 14,
        children: [
          const PiggyBank(),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${keepWords(context, l10n.savedLabel)}\n',
                semanticsLabel: '${l10n.savedLabel}\n',
                children: [
                  TextSpan(
                    text: keepWords(context, saved),
                    semanticsLabel: saved,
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
