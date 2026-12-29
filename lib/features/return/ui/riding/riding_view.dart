import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../application/return_state.dart';
import '../../domain/value_object/fare_rule.dart';
import '../labels.dart';
import 'fare_sheet.dart';
import 'map_buttons.dart';
import 'map_sketch.dart';
import 'ride_card.dart';
import '../../../../design/tokens/shape.dart';

class RidingView extends StatefulWidget {
  const RidingView({
    required this.startedAt,
    required this.fareRule,
    required this.stopped,
    required this.onReturn,
    required this.onReportFault,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final StoppedReturn? stopped;
  final VoidCallback onReturn;
  final VoidCallback onReportFault;

  @override
  State<RidingView> createState() => _RidingViewState();
}

class _RidingViewState extends State<RidingView> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final estimate = widget.fareRule.price(
      clock.now().difference(widget.startedAt),
    );
    final pinned = pinsActions(context);
    final button = Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: FilledButton(
        onPressed: widget.onReturn,
        child: Text(l10n.returnButton, textAlign: TextAlign.center),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const MapSketch(),
        Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          RideCard(minutes: estimate.minutes),
                          if (widget.stopped case final stopped?)
                            _StoppedToast(stopped),
                          Expanded(
                            child: MapButtons(
                              onReportFault: widget.onReportFault,
                            ),
                          ),
                          FareSheet(
                            rule: widget.fareRule,
                            estimate: estimate,
                            button: pinned ? null : button,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (pinned) ColoredBox(color: colors.surface, child: button),
          ],
        ),
      ],
    );
  }
}

/// 스낵바처럼 보이지만, 놓치지 않게 다시 반납할 때까지 남긴다.
class _StoppedToast extends StatelessWidget {
  const _StoppedToast(this.stopped);
  final StoppedReturn stopped;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: HostColors.toast,
        borderRadius: BorderRadius.circular(Corner.sm),
      ),
      child: Semantics(
        liveRegion: true,
        child: Text(
          switch (stopped) {
            StoppedReturn.timedOut => l10n.ridingTimedOut,
            StoppedReturn.cancelled => l10n.ridingCancelled,
          },
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}
