import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/popup.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';
import 'package:return_assistant/design/layouts/outcome_layout.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../application/state/parking_log_notifier.dart';
import '../domain/entity/parking_record.dart';
import '../domain/value_object/parking_rule.dart';
import 'labels.dart';
import 'parts/parking_header.dart';
import 'parts/record_photo.dart';

/// 기록 하나를 보이고, 한 번 물은 뒤에 지운다.
class ParkingRecordView extends ConsumerStatefulWidget {
  const ParkingRecordView(this.returnId, {required this.onClose, super.key});
  final String returnId;
  final VoidCallback onClose;

  @override
  ConsumerState<ParkingRecordView> createState() => _ParkingRecordViewState();
}

class _ParkingRecordViewState extends ConsumerState<ParkingRecordView> {
  /// 지운 뒤 화면이 닫히는 동안에도 내용을 그대로 둔다.
  ParkingRecord? _seen;
  bool _asking = false;
  bool _deleting = false;
  bool _failed = false;

  Future<void> _delete() async {
    if (_deleting) return;
    _deleting = true;
    final log = ref.read(parkingLogProvider.notifier);
    final removed = await log.remove(widget.returnId);
    if (!mounted) return;
    setState(() {
      _asking = false;
      _deleting = false;
      _failed = !removed;
    });
    if (removed) widget.onClose();
  }

  void _ask(bool asking) => setState(() {
    _asking = asking;
    _failed = false;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final log = ref.watch(parkingLogProvider);
    final record = _seen = log.value?.find(widget.returnId) ?? _seen;
    return PopScope(
      canPop: !_asking,
      onPopInvokedWithResult: (left, _) {
        if (!left) _ask(false);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: _asking,
            child: ExcludeSemantics(
              excluding: _asking,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BackButton(
                      style: growingButton(context),
                      onPressed: widget.onClose,
                    ),
                    Expanded(
                      child: switch (record) {
                        final record? => _Record(
                          record,
                          failed: _failed,
                          onDelete: () => _ask(true),
                        ),
                        null when log.isLoading => const SizedBox.shrink(),
                        null => OutcomeLayout(
                          picture: const Icon(Icons.search_off),
                          title: l10n.parkingGoneTitle,
                          body: l10n.parkingGoneBody,
                        ),
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_asking)
            Popup(
              picture: const Icon(Icons.delete_outline),
              title: l10n.parkingDeleteTitle,
              body: [l10n.parkingDeleteBody],
              button: l10n.parkingDeleteYes,
              onPressed: () => unawaited(_delete()),
              secondary: l10n.parkingDeleteNo,
              onSecondary: () => _ask(false),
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
          ParkingHeader(l10n.parkingTitle(record.parkedAt, now: clock.now())),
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
