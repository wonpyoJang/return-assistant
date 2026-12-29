import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../application/return_state.dart';
import '../domain/parking_judge.dart';
import '../domain/return_policy.dart';
import 'labels.dart';
import 'parts.dart';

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
                            _LateCard(issue)
                          else ...[
                            _JudgeCard(state.review),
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
                            style: discountStyle,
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

/// 원본의 광고 자리에 AI가 사진을 보고 내린 결과를 둔다.
class _JudgeCard extends StatelessWidget {
  const _JudgeCard(this.review);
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
      borderRadius: BorderRadius.circular(16),
      child: ColoredBox(
        color: JudgeCardColors.night,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0.65, 0.1),
                  radius: 0.9,
                  colors: [JudgeCardColors.glow, JudgeCardColors.night],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: 14,
                    bottom: 2,
                    child: Icon(
                      review == null
                          ? Icons.pedal_bike
                          : Icons.manage_search_rounded,
                      size: 88,
                      color: JudgeCardColors.picture,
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
                              color: JudgeCardColors.quiet,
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
                                    color: JudgeCardColors.highlight,
                                  ),
                                ),
                              ],
                            ),
                            textScaler: textScaler.clamp(maxScaleFactor: 2),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: JudgeCardColors.footer,
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
              child: Text(
                footer,
                style: const TextStyle(
                  color: JudgeCardColors.night,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 배너를 닫은 뒤에도 무엇을 옮길지 볼 수 있게 AI 결과 자리에 남긴다.
class _LateCard extends StatelessWidget {
  const _LateCard(this.issue);
  final ParkingIssue issue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        color: NoticeColors.ground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: NoticeColors.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 6,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: NoticeColors.ink,
                ),
                Expanded(
                  child: Text(
                    l10n.noticeLate,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              l10n.issueTitle(issue),
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 2),
              style: const TextStyle(
                fontSize: 23,
                height: 1.35,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              l10n.issueLate(issue),
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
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
        borderRadius: BorderRadius.circular(10),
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
          const Icon(Icons.savings, size: 38, color: HostColors.membership),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${l10n.savedLabel}\n',
                children: [
                  TextSpan(
                    text: l10n.savedAmount(l10n.fare(discount)),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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
