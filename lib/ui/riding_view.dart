import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../domain/fare_rule.dart';
import '../l10n/labels.dart';
import '../return_state.dart';
import 'map_sketch.dart';
import 'theme.dart';

/// 화면을 채우려고 지어낸 값. 기기에서 읽지 않는다.
const _sampleKilometers = 1.4;
const _sampleBattery = 90;

class RidingView extends StatefulWidget {
  const RidingView({
    required this.startedAt,
    required this.fareRule,
    required this.stopped,
    required this.onReturn,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final StoppedReturn? stopped;
  final VoidCallback onReturn;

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
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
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
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _RideCard(minutes: estimate.minutes),
                        const SizedBox(height: 24),
                        _FareSheet(
                          perMinute: widget.fareRule.perMinute,
                          fare: estimate.fare,
                          stopped: widget.stopped,
                          button: pinned ? null : button,
                        ),
                      ],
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

class _RideCard extends StatelessWidget {
  const _RideCard({required this.minutes});
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final zone = texts.bodyMedium?.copyWith(
      color: colors.onTertiaryContainer,
      fontWeight: FontWeight.w700,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _Ends(
              start: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.ridingTitle(minutes),
                    style: texts.headlineSmall,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 2),
                  ),
                  Text(
                    l10n.ridingDistance(_sampleKilometers),
                    style: texts.bodyMedium,
                  ),
                ],
              ),
              end: Semantics(
                label: l10n.ridingBattery(_sampleBattery),
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$_sampleBattery%', style: texts.titleMedium),
                    const SizedBox(width: 6),
                    const RotatedBox(
                      quarterTurns: 1,
                      child: Icon(Icons.battery_6_bar),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colors.tertiaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: _Ends(
              start: Text(l10n.ridingHere, style: texts.bodyMedium),
              end: Text(l10n.ridingReturnZone, style: zone),
            ),
          ),
        ],
      ),
    );
  }
}

class _FareSheet extends StatelessWidget {
  const _FareSheet({
    required this.perMinute,
    required this.fare,
    required this.stopped,
    required this.button,
  });

  final int perMinute;
  final int fare;
  final StoppedReturn? stopped;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final stoppedText = switch (stopped) {
      StoppedReturn.timedOut => l10n.ridingTimedOut,
      StoppedReturn.cancelled => l10n.ridingCancelled,
      null => null,
    };
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
            child: Column(
              children: [
                if (stoppedText != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(stoppedText, style: texts.bodyMedium),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _Ends(
                  start: Text.rich(
                    TextSpan(
                      children: [
                        const WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Icon(Icons.bolt, color: boltColor),
                        ),
                        TextSpan(text: ' ${l10n.ridingPowerAssist}'),
                      ],
                    ),
                    style: texts.titleMedium,
                  ),
                  end: Text(
                    l10n.ridingPerMinute(l10n.fare(perMinute)),
                    style: texts.bodyMedium,
                  ),
                ),
                Divider(height: 32, color: colors.surfaceContainerHigh),
                _Ends(
                  start: Text(l10n.ridingPayment, style: texts.bodyMedium),
                  end: Text(l10n.ridingPaymentCard, style: texts.titleMedium),
                ),
                Divider(height: 32, color: colors.surfaceContainerHigh),
                _Ends(
                  start: Text(
                    l10n.ridingEstimatedFare,
                    style: texts.titleMedium,
                  ),
                  end: Text(l10n.fare(fare), style: texts.titleLarge),
                ),
              ],
            ),
          ),
          ?button,
        ],
      ),
    );
  }
}

/// 양 끝에 놓고, 글자가 커서 한 줄에 안 들어가면 다음 줄로 내린다.
class _Ends extends StatelessWidget {
  const _Ends({required this.start, required this.end});
  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [start, end],
      ),
    );
  }
}
