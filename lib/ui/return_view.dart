import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/fare_rule.dart';
import '../domain/parking_judge.dart';
import '../l10n/labels.dart';
import '../return_cubit.dart';
import '../return_state.dart';

class ReturnView extends StatelessWidget {
  const ReturnView({
    required this.startedAt,
    required this.fareRule,
    required this.camera,
    this.onRideAgain,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final Widget Function(
    int secondsLeft,
    ValueChanged<ParkingPhoto> onPhoto,
    VoidCallback onCancel,
  )
  camera;
  final VoidCallback? onRideAgain;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReturnCubit>();
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ReturnCubit, ReturnState>(
      listenWhen: (before, now) => before.runtimeType != now.runtimeType,
      listener: (_, state) => _vibrate(state),
      builder: (context, state) => switch (state) {
        Riding(:final stopped) => _Riding(
          startedAt: startedAt,
          fareRule: fareRule,
          stopped: stopped,
          onReturn: cubit.pressReturn,
        ),
        ReadingGuide() => _Message(
          icon: Icons.photo_camera_outlined,
          title: l10n.guideTitle,
          body: l10n.guideBody,
          button: l10n.guideButton,
          onPressed: cubit.closeGuide,
          secondary: l10n.keepRidingButton,
          onSecondary: cubit.cancel,
        ),
        Shooting(:final secondsLeft) => camera(
          secondsLeft,
          cubit.takePhoto,
          cubit.cancel,
        ),
        Judging() => _Message(
          busy: true,
          title: l10n.judgingTitle,
          body: l10n.judgingBody(ReturnCubit.judgeTimeout.inSeconds),
        ),
        NeedsMove(:final issue, :final canSkip) => _Message(
          icon: Icons.warning_amber_rounded,
          title: l10n.issueTitle(issue),
          body:
              '${l10n.issueGuide(issue)}\n'
              '${issue.needsMove ? l10n.moveFarePaused : l10n.retakeFarePaused}',
          button: issue.needsMove ? l10n.movedRetakeButton : l10n.retakeButton,
          onPressed: cubit.retake,
          secondary: canSkip ? l10n.returnAnywayButton : null,
          onSecondary: cubit.skipMove,
        ),
        Sending(:final failures) when failures > 0 => _Message(
          icon: Icons.cloud_off_outlined,
          title: l10n.sendFailedTitle,
          body: l10n.sendFailedBody,
          button: l10n.sendNowButton,
          onPressed: cubit.sendNow,
        ),
        Sending() => _Message(busy: true, title: l10n.sendingTitle),
        Returned(:final receipt, :final review, :final mayNotify) => _Message(
          icon: Icons.check_circle_outline,
          title: l10n.returnedTitle,
          body: [
            l10n.returnedReceipt(receipt.minutes, l10n.fare(receipt.fare)),
            if (review != null) l10n.returnedReview(l10n.reviewReason(review)),
            if (mayNotify) l10n.returnedMayNotify,
          ].join('\n\n'),
          button: onRideAgain == null ? null : l10n.rideAgainButton,
          onPressed: onRideAgain,
        ),
      },
    );
  }
}

/// 화면을 보지 않고 기기를 옮기는 동안에도 알 수 있게 한다.
void _vibrate(ReturnState state) {
  switch (state) {
    case NeedsMove():
      unawaited(HapticFeedback.warningNotification());
    case Returned():
      unawaited(HapticFeedback.successNotification());
    default:
  }
}

class _Riding extends StatefulWidget {
  const _Riding({
    required this.startedAt,
    required this.fareRule,
    required this.stopped,
    required this.onReturn,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final StoppedReturn? stopped;
  final VoidCallback onReturn;

  @override
  State<_Riding> createState() => _RidingState();
}

class _RidingState extends State<_Riding> {
  late final Timer _tick = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final estimate = widget.fareRule.price(
      clock.now().difference(widget.startedAt),
    );
    return _Message(
      icon: Icons.pedal_bike,
      title: l10n.ridingTitle(estimate.minutes),
      body: l10n.ridingFare(l10n.fare(estimate.fare)),
      announce: false,
      alert: switch (widget.stopped) {
        StoppedReturn.timedOut => l10n.ridingTimedOut,
        StoppedReturn.cancelled => l10n.ridingCancelled,
        null => null,
      },
      button: l10n.returnButton,
      onPressed: widget.onReturn,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    this.body,
    this.announce = true,
    this.alert,
    this.icon,
    this.busy = false,
    this.button,
    this.onPressed,
    this.secondary,
    this.onSecondary,
  });

  final String title;
  final String? body;

  /// 스크린 리더가 바뀐 글을 바로 읽는다. 계속 바뀌는 글에는 끈다.
  final bool announce;
  final String? alert;
  final IconData? icon;
  final bool busy;
  final String? button;
  final VoidCallback? onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    // 글자가 아주 크면 버튼이 안내를 가리므로 글과 함께 스크롤한다.
    final pinned = textScaler.scale(10) <= 15;
    final actions = [
      if (button case final button?)
        FilledButton(
          onPressed: onPressed,
          child: Text(button, textAlign: TextAlign.center),
        ),
      if (secondary case final secondary?)
        Center(
          child: TextButton(onPressed: onSecondary, child: Text(secondary)),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _scrollWhenLong([
              const Spacer(),
              if (busy)
                const SizedBox.square(
                  dimension: 48,
                  child: CircularProgressIndicator(),
                )
              else
                Icon(icon, size: 56, color: theme.colorScheme.primary),
              const SizedBox(height: 24),
              MergeSemantics(
                child: Semantics(
                  liveRegion: announce,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.headlineMedium,
                        // iOS처럼 이미 큰 제목은 본문보다 덜 키워 본문이 보이게 한다.
                        textScaler: textScaler.clamp(maxScaleFactor: 2),
                      ),
                      const SizedBox(height: 12),
                      if (body case final body?)
                        Text(body, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
              ),
              if (alert case final alert?) ...[
                const SizedBox(height: 24),
                Semantics(
                  liveRegion: true,
                  child: Text(alert, style: theme.textTheme.bodyLarge),
                ),
              ],
              const Spacer(flex: 2),
              if (!pinned) ...[const SizedBox(height: 24), ...actions],
            ]),
          ),
          if (pinned) ...actions,
        ],
      ),
    );
  }

  /// 말이 긴 언어나 작은 화면에서도 넘치지 않게 한다.
  Widget _scrollWhenLong(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: box.maxHeight,
            minWidth: box.maxWidth,
          ),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
