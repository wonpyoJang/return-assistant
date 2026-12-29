import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../application/return_state.dart';
import '../domain/fare_rule.dart';
import '../domain/return_server.dart';
import 'labels.dart';
import 'map_sketch.dart';
import 'parts.dart';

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
                          _RideCard(minutes: estimate.minutes),
                          if (widget.stopped case final stopped?)
                            _StoppedToast(stopped),
                          const Expanded(child: _MapButtons()),
                          _FareSheet(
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

class _RideCard extends StatelessWidget {
  const _RideCard({required this.minutes});
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 28, 12, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: EndsRow(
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
                  const SizedBox(height: 4),
                  Text(
                    l10n.ridingDistance(_sampleKilometers),
                    style: texts.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              end: Semantics(
                label: l10n.ridingBattery(_sampleBattery),
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$_sampleBattery%',
                      style: texts.bodyLarge?.copyWith(height: 1),
                    ),
                    const SizedBox(width: 8),
                    const _Battery(),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: colors.tertiaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: EndsRow(
              start: Text.rich(
                TextSpan(
                  children: [
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: _PinDot(size: 12, halo: 3),
                      ),
                    ),
                    TextSpan(text: l10n.ridingAddress),
                  ],
                ),
                style: texts.bodyMedium,
              ),
              end: Text(
                l10n.ridingReturnZone,
                style: texts.bodyMedium?.copyWith(
                  color: colors.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Battery extends StatelessWidget {
  const _Battery();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 27,
          height: 17,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            border: Border.all(color: colors.outline),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Row(
            spacing: 1.5,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var cell = 0; cell < 4; cell++)
                Expanded(child: ColoredBox(color: colors.onSurface)),
            ],
          ),
        ),
        Container(width: 2, height: 7, color: colors.outline),
      ],
    );
  }
}

class _PinDot extends StatelessWidget {
  const _PinDot({required this.size, required this.halo});
  final double size;
  final double halo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: HostColors.pin,
        border: Border.all(
          color: halo > 4 ? Colors.white : Colors.transparent,
          width: halo > 4 ? 2.5 : 0,
        ),
        boxShadow: [
          BoxShadow(
            color: HostColors.pin.withValues(alpha: 0.25),
            spreadRadius: halo,
          ),
        ],
      ),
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
        borderRadius: BorderRadius.circular(8),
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

/// 모양만 있다. 누를 수 없으므로 스크린 리더도 읽지 않는다.
class _MapButtons extends StatelessWidget {
  const _MapButtons();

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 120),
        child: Stack(
          children: [
            const Align(
              alignment: Alignment(0, 0.42),
              child: _PinDot(size: 21, halo: 11),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                decoration: ShapeDecoration(
                  color: colors.surface,
                  shape: const StadiumBorder(),
                  shadows: const [
                    BoxShadow(color: Color(0x26000000), blurRadius: 8),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Icon(Icons.person_add_alt_1, size: 18),
                    Text(
                      AppLocalizations.of(context).ridingAddRider,
                      textScaler: TextScaler.noScaling,
                      style: texts.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(0, 0, 12, 10),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFF3B3C40),
                  child: Icon(Icons.replay, size: 20, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FareSheet extends StatelessWidget {
  const _FareSheet({
    required this.rule,
    required this.estimate,
    required this.button,
  });

  final FareRule rule;
  final Receipt estimate;
  final Widget? button;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final quiet = texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant);
    final value = texts.bodyLarge?.copyWith(height: 1.2);
    const round = BorderRadius.vertical(top: Radius.circular(18));
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: HostColors.membership,
        borderRadius: round,
      ),
      child: Column(
        children: [
          if (rule.flatStart case final flat?)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  const MembershipBadge(),
                  Text(
                    l10n.membershipApplied(flat.minutes, l10n.fare(flat.fare)),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: round,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: Column(
                    children: [
                      EndsRow(
                        start: Text.rich(
                          TextSpan(
                            children: [
                              const WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(
                                  Icons.bolt,
                                  size: 30,
                                  color: HostColors.bolt,
                                ),
                              ),
                              TextSpan(text: ' ${l10n.ridingPowerAssist}  '),
                              TextSpan(text: l10n.ridingSpeed, style: quiet),
                            ],
                          ),
                          style: texts.titleMedium,
                        ),
                        end: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: ShapeDecoration(
                            color: colors.surfaceContainerLow,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            l10n.ridingPerMinute(l10n.fare(rule.perMinute)),
                            style: texts.bodyMedium,
                          ),
                        ),
                      ),
                      const Divider(height: 34),
                      EndsRow(
                        start: Text(l10n.ridingPayment, style: quiet),
                        end: _More(Text(l10n.ridingPaymentCard, style: value)),
                      ),
                      if (estimate.discount > 0) ...[
                        const SizedBox(height: 16),
                        EndsRow(
                          start: DiscountLabel(l10n.ridingDiscount),
                          end: _More(
                            Text(
                              l10n.discountAmount(l10n.fare(estimate.discount)),
                              style: discountStyle,
                            ),
                          ),
                        ),
                        if (rule.flatStart case final flat?)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 22),
                              child: Text(
                                l10n.membershipDetail(
                                  flat.minutes,
                                  l10n.fare(flat.fare),
                                ),
                                style: texts.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                      ],
                      const Divider(height: 34),
                      EndsRow(
                        start: Text(
                          l10n.ridingEstimatedFare,
                          style: texts.titleMedium,
                        ),
                        end: Text(
                          l10n.fare(estimate.fare),
                          style: texts.titleLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                ?button,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 원본처럼 화살표를 붙이지만 눌리지는 않는다.
class _More extends StatelessWidget {
  const _More(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: child),
        const SizedBox(width: 4),
        Icon(
          Icons.chevron_right,
          size: 18,
          color: Theme.of(context).colorScheme.outline,
        ),
      ],
    );
  }
}
