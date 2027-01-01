import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/design.dart';

import '../application/state/parking_log_notifier.dart';
import '../domain/entity/parking_log.dart';
import 'labels.dart';
import 'parts/more_records.dart';
import 'parts/parking_header.dart';
import 'parts/record_row.dart';
import 'parts/score_bars.dart';
import 'parts/score_ring.dart';

class ParkingHistoryView extends ConsumerWidget {
  const ParkingHistoryView({
    required this.onOpen,
    required this.onClose,
    super.key,
  });
  final ValueChanged<String> onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BackButton(style: growingButton(context), onPressed: onClose),
          Expanded(
            child: switch (ref.watch(parkingLogProvider)) {
              AsyncData(value: final log?) when log.records.isEmpty =>
                OutcomeLayout(
                  picture: const Icon(Icons.pedal_bike),
                  title: l10n.parkingNoneTitle,
                  body: l10n.parkingNoneBody,
                ),
              AsyncData(value: final log?) => _History(log, onOpen: onOpen),
              AsyncData() || AsyncError() => OutcomeLayout(
                picture: const Icon(Icons.refresh),
                title: l10n.parkingFailedTitle,
                body: l10n.parkingFailedBody,
                actions: [
                  MainButton(
                    l10n.parkingRetry,
                    onPressed: ref.read(parkingLogProvider.notifier).reload,
                  ),
                ],
              ),
              // 휴대폰에서 바로 읽으므로 기다리라는 말이 깜빡이지 않게 비워 둔다.
              AsyncLoading() => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History(this.log, {required this.onOpen});
  final ParkingLog log;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: LargeTextBar(
        builder: (controller) => ListView.builder(
          controller: controller,
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + Space.s16,
          ),
          itemCount: 1 + log.records.length + (log.hasMore ? 1 : 0),
          itemBuilder: (_, index) {
            if (index > log.records.length) {
              return MoreRecords(key: ValueKey(log.records.length));
            }
            if (index > 0) {
              final record = log.records[index - 1];
              return ReadingWidth(
                max: ReadingWidth.list,
                child: RecordRow(record, onTap: () => onOpen(record.returnId)),
              );
            }
            return ReadingWidth(
              max: ReadingWidth.list,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ParkingHeader(l10n.parkingHistoryTitle),
                  // 낮은 창에서는 나란히 두어 목록의 첫 줄까지 보인다.
                  if (isShortWindow(context) && pinsActions(context))
                    ScoreRing(log, size: 96, beside: ScoreBars(log))
                  else ...[
                    ScoreRing(log),
                    const SizedBox(height: Space.s16),
                    ScoreBars(log),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.s24,
                      Space.s20,
                      Space.s24,
                      Space.s4,
                    ),
                    child: Semantics(
                      header: true,
                      child: WordText(
                        l10n.parkingListTitle,
                        style: DesignText.titleSm,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
