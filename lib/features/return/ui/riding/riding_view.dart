import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/design/design.dart';

import '../../application/state/return_state.dart';
import '../../domain/value_object/fare_rule.dart';
import '../../domain/value_object/receipt.dart';
import '../labels.dart';
import 'dart:async';
import 'fare_sheet.dart';
import 'map_buttons.dart';
import 'map_sketch.dart';
import 'ride_card.dart';

class RidingView extends StatefulWidget {
  const RidingView({
    required this.startedAt,
    required this.fareRule,
    required this.stopped,
    required this.onReturn,
    required this.onReportFault,
    this.placeBar,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final StoppedReturn? stopped;
  final VoidCallback onReturn;
  final VoidCallback onReportFault;
  final Widget? placeBar;

  @override
  State<RidingView> createState() => _RidingViewState();
}

class _RidingViewState extends State<RidingView> {
  late final Timer _tick;
  late Receipt _estimate;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      // 요금은 1분에 한 번 바뀐다. 나머지 59초는 화면을 다시 만들지 않는다.
      if (_price() != _estimate) setState(() {});
    });
  }

  Receipt _price() =>
      widget.fareRule.price(clock.now().difference(widget.startedAt));

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final estimate = _estimate = _price();
    // 큰 글자에서는 반납이 안 됐다는 말이 화면 밖으로 밀리지 않게 맨 위에 둔다.
    final large = isLargeText(context);
    final notices = ReadingWidth(
      child: Column(
        children: [
          const _OfflineNotice(),
          if (widget.stopped case final stopped?) _StoppedToast(stopped),
        ],
      ),
    );
    // 낮은 창에서는 예상 요금까지 첫 화면에 보인다.
    final short = isShortWindow(context);
    // 큰 글자에는 나란히 둔 칸이 좁다.
    final beside = isSideBySideWindow(context) && !large;
    final mapButtons = MapButtons(onReportFault: widget.onReportFault);
    final info = Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => LargeTextScroll(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      if (large) notices,
                      RideCard(
                        minutes: estimate.minutes,
                        placeBar: short ? null : widget.placeBar,
                      ),
                      if (!large) notices,
                      if (!short && !beside) Expanded(child: mapButtons),
                      FareSheet(
                        rule: widget.fareRule,
                        estimate: estimate,
                        belowTotal: widget.placeBar,
                      ),
                      if (short && !beside)
                        Padding(
                          padding: const EdgeInsets.all(Space.s12),
                          child: MapPill(
                            icon: Icons.build_outlined,
                            label: l10n.ridingReportFault,
                            onTap: widget.onReportFault,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        // 요금이 붙는 동안이라, 글자가 아무리 커도 찾지 않고 누르게 한다.
        ColoredBox(
          color: colors.surface,
          child: ReadingWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: MainButton(l10n.returnButton, onPressed: widget.onReturn),
            ),
          ),
        ),
      ],
    );
    if (beside) {
      return Row(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [const MapSketch(), mapButtons],
            ),
          ),
          SizedBox(
            width: (MediaQuery.sizeOf(context).width * 0.4).clamp(360, 400),
            child: ColoredBox(color: colors.surface, child: info),
          ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        if (short) ColoredBox(color: colors.surface) else const MapSketch(),
        info,
      ],
    );
  }
}

/// 끊긴 것을 미리 알려, 반납을 누르고 나서야 놀라지 않게 한다.
class _OfflineNotice extends ConsumerWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isOnlineProvider)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      // 이용자가 고칠 문제가 아니라 노랗게 부르지 않는다.
      child: Toast(
        AppLocalizations.of(context).ridingOffline,
        icon: Icons.cloud_off,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Toast(switch (stopped) {
        StoppedReturn.timedOut => l10n.ridingTimedOut,
        StoppedReturn.cancelled => l10n.ridingCancelled,
      }),
    );
  }
}
