import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/design.dart';

import '../application/state/parking_log_notifier.dart';
import '../domain/entity/parking_log.dart';
import '../domain/entity/parking_record.dart';
import '../domain/value_object/parking_rule.dart';
import 'labels.dart';
import 'parts/more_records.dart';
import 'parts/parking_header.dart';
import 'parts/record_photo.dart';

/// 기록 하나를 보이고, 옆으로 밀어 목록의 차례대로 앞뒤 기록을 본다. 지우기는
/// 한 번 물은 뒤에 한다.
class ParkingRecordView extends ConsumerStatefulWidget {
  const ParkingRecordView(this.returnId, {required this.onClose, super.key});

  /// 처음 보이는 기록.
  final String returnId;
  final VoidCallback onClose;

  @override
  ConsumerState<ParkingRecordView> createState() => _ParkingRecordViewState();
}

class _ParkingRecordViewState extends ConsumerState<ParkingRecordView> {
  /// 지운 뒤 화면이 닫히는 동안에도 내용을 그대로 둔다.
  ParkingLog? _seen;

  /// 처음 보일 기록을 찾은 뒤에 만든다.
  PageController? _pages;
  int _index = 0;

  /// 지울지 묻고 있는 기록과 지우지 못한 기록.
  String? _asking;
  String? _failed;
  bool _deleting = false;

  @override
  void dispose() {
    _pages?.dispose();
    super.dispose();
  }

  Future<void> _delete(String returnId) async {
    if (_deleting) return;
    _deleting = true;
    final log = ref.read(parkingLogProvider.notifier);
    final removed = await log.remove(returnId);
    if (!mounted) return;
    setState(() {
      _asking = null;
      _deleting = removed;
      _failed = removed ? null : returnId;
    });
    if (removed) widget.onClose();
  }

  void _ask(String? returnId) => setState(() {
    _asking = returnId;
    _failed = null;
  });

  void _turnTo(int index) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages!.jumpToPage(index);
    } else {
      unawaited(
        _pages!.animateToPage(
          index,
          duration: Motion.slide,
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  PageController? _open(ParkingLog? log) {
    if (_pages != null || log == null) return _pages;
    final index = log.records.indexWhere(
      (record) => record.returnId == widget.returnId,
    );
    if (index < 0) return null;
    return _pages = PageController(initialPage: _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(parkingLogProvider);
    if (!_deleting) _seen = now.value ?? _seen;
    final log = _seen;
    final pages = _open(log);
    final asking = _asking;
    // 아직 읽지 않은 기록이 있으면 끝에 이어 읽는 쪽을 하나 더 둔다.
    final count = log == null ? 0 : log.records.length + (log.hasMore ? 1 : 0);
    return PopScope(
      canPop: asking == null,
      onPopInvokedWithResult: (left, _) {
        if (!left) _ask(null);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: asking != null,
            child: ExcludeSemantics(
              excluding: asking != null,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        BackButton(
                          style: growingButton(context),
                          onPressed: widget.onClose,
                        ),
                        const Spacer(),
                        // 밀 수 없거나 밀리는 줄 모르는 사람도 넘길 수 있다.
                        if (pages != null && count > 1) ...[
                          IconButton(
                            style: growingButton(context),
                            tooltip: l10n.parkingNewer,
                            onPressed: _index > 0
                                ? () => _turnTo(_index - 1)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          IconButton(
                            style: growingButton(context),
                            tooltip: l10n.parkingOlder,
                            onPressed: _index < count - 1
                                ? () => _turnTo(_index + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ],
                    ),
                    Expanded(
                      child: pages != null && log != null
                          ? PageView.builder(
                              controller: pages,
                              onPageChanged: (index) =>
                                  setState(() => _index = index),
                              itemCount: count,
                              itemBuilder: (_, index) {
                                if (index == log.records.length) {
                                  return Center(
                                    child: MoreRecords(key: ValueKey(index)),
                                  );
                                }
                                final record = log.records[index];
                                return _Record(
                                  record,
                                  failed: _failed == record.returnId,
                                  onDelete: () => _ask(record.returnId),
                                );
                              },
                            )
                          : now.isLoading
                          ? const SizedBox.shrink()
                          : OutcomeLayout(
                              picture: const Icon(Icons.search_off),
                              title: l10n.parkingGoneTitle,
                              body: l10n.parkingGoneBody,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (asking != null)
            Popup(
              picture: const Icon(Icons.delete_outline),
              title: l10n.parkingDeleteTitle,
              body: [l10n.parkingDeleteBody],
              button: l10n.parkingDeleteYes,
              onPressed: () => unawaited(_delete(asking)),
              secondary: l10n.parkingDeleteNo,
              onSecondary: () => _ask(null),
            ),
        ],
      ),
    );
  }
}

class _Record extends StatelessWidget {
  const _Record(this.record, {required this.failed, required this.onDelete});
  final ParkingRecord record;

  /// 지우지 못했다.
  final bool failed;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, :brightness) = Theme.of(context);
    final quiet = DesignText.bodySm.copyWith(color: colors.onSurfaceVariant);
    final broken = record.broken;
    final toFix = ParkingRule.values.where(
      (rule) => broken?.contains(rule) ?? false,
    );
    return ActionsLayout(
      actions: [
        if (failed)
          Semantics(
            liveRegion: true,
            child: WordText(
              l10n.parkingDeleteFailed,
              textAlign: TextAlign.center,
              style: DesignText.bodySm.copyWith(
                color: DesignColors.lost.on(brightness),
              ),
            ),
          ),
        QuietButton(l10n.parkingDelete, onPressed: onDelete),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 버튼으로 넘기면 초점이 버튼에 남아, 바뀐 기록을 따로 읽어 준다.
          Semantics(
            liveRegion: true,
            child: ParkingHeader(
              l10n.parkingTitle(record.parkedAt, now: clock.now()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: Space.s4,
              children: [
                WordText(
                  l10n.parkingScore(record.score),
                  style: DesignText.display,
                ),
                WordText(l10n.parkingRideOf(record), style: quiet),
              ],
            ),
          ),
          RecordPhoto(record.returnId),
          const SizedBox(height: Space.s12),
          if (broken == null)
            _Tip(title: l10n.parkingUnchecked, body: l10n.parkingUncheckedBody)
          else
            for (final rule in ParkingRule.values)
              _RuleRow(rule, kept: !broken.contains(rule)),
          if (toFix.isNotEmpty)
            _Tip(
              title: l10n.parkingTipTitle,
              body: toFix.map(l10n.parkingTip).join('\n'),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.s24,
              Space.s16,
              Space.s24,
              Space.s16,
            ),
            child: WordText(l10n.parkingKeptOnPhone, style: quiet),
          ),
        ],
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(this.rule, {required this.kept});
  final ParkingRule rule;
  final bool kept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, :brightness) = Theme.of(context);
    final color = kept
        ? colors.onSurfaceVariant
        : DesignColors.lost.on(brightness);
    final points = WordText(
      l10n.parkingOutOf(kept ? rule.points : 0, rule.points),
      style: DesignText.titleSm.copyWith(color: kept ? null : color),
    );
    final beside = pinsActions(context);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s24,
          vertical: Space.s12,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outlineVariant)),
        ),
        child: Row(
          spacing: Space.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WordText(l10n.parkingRule(rule), style: DesignText.titleSm),
                  WordText(
                    kept ? l10n.parkingKept : l10n.parkingLost,
                    style: DesignText.bodySm.copyWith(color: color),
                  ),
                  if (!beside) points,
                ],
              ),
            ),
            if (beside) points,
          ],
        ),
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.fromLTRB(Space.s20, Space.s16, Space.s20, 0),
        padding: const EdgeInsets.all(Space.s16),
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(Corner.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: Space.s4,
          children: [
            WordText(
              title,
              style: DesignText.titleSm.copyWith(
                color: colors.onTertiaryContainer,
              ),
            ),
            WordText(body, style: DesignText.body),
          ],
        ),
      ),
    );
  }
}
