import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/summary_card.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../application/state/latest_parking_notifier.dart';
import '../application/state/parking_log_notifier.dart';
import 'labels.dart';

/// 반납 완료 화면에 놓는 한 줄. 이번 기록이 남지 않았으면 보이지 않는다.
class ParkingScoreBar extends ConsumerWidget {
  const ParkingScoreBar({
    required this.waiting,
    required this.onOpen,
    super.key,
  });

  /// 늦은 답이 아직 오는 중이다.
  final bool waiting;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = ref.watch(latestParkingProvider);
    final log = ref.watch(parkingLogProvider).value;
    final record = latest == null ? null : log?.find(latest);
    if (log == null || record == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: SummaryCard(
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Space.s8,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Space.s16,
                runSpacing: Space.s8,
                children: [
                  _Score(
                    l10n.parkingNow,
                    waiting
                        ? l10n.parkingWaiting
                        : l10n.parkingScore(record.score),
                  ),
                  _Score(l10n.parkingMine, l10n.parkingScore(log.myScore)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: WordText(
                          l10n.parkingOpen,
                          style: DesignText.label.copyWith(
                            color: colors.tertiary,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: growingIcon(context, Extent.iconSm),
                        color: colors.tertiary,
                      ),
                    ],
                  ),
                ],
              ),
              if (record.broken case final broken?
                  when broken.isNotEmpty && !waiting)
                WordText(
                  l10n.parkingLosses(broken),
                  style: DesignText.bodySm.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Score extends StatelessWidget {
  const _Score(this.name, this.score);
  final String name;
  final String score;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      WordText(
        name,
        style: DesignText.bodySm.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      WordText(score, style: DesignText.titleMd),
    ],
  );
}
