import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/demo_world.dart';
import '../domain/parking_judge.dart';
import '../l10n/labels.dart';
import '../return_cubit.dart';
import '../return_state.dart';

class ReturnView extends StatelessWidget {
  const ReturnView({
    required this.startedAt,
    required this.camera,
    this.onRideAgain,
    super.key,
  });

  final DateTime startedAt;
  final Widget Function(int secondsLeft, ValueChanged<ParkingPhoto> onPhoto)
  camera;
  final VoidCallback? onRideAgain;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReturnCubit>();
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<ReturnCubit, ReturnState>(
      builder: (context, state) => switch (state) {
        Riding(:final timedOut) => _Riding(
          startedAt: startedAt,
          timedOut: timedOut,
          onReturn: cubit.pressReturn,
        ),
        ReadingGuide() => _Message(
          icon: Icons.photo_camera_outlined,
          title: l10n.guideTitle,
          body: l10n.guideBody,
          button: l10n.guideButton,
          onPressed: cubit.closeGuide,
        ),
        Shooting(:final secondsLeft) => camera(secondsLeft, cubit.takePhoto),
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
        Returned(:final receipt, :final review) => _Message(
          icon: Icons.check_circle_outline,
          title: l10n.returnedTitle,
          body: [
            l10n.returnedReceipt(receipt.minutes, l10n.fare(receipt.fare)),
            if (review != null) l10n.returnedReview(l10n.reviewReason(review)),
          ].join('\n\n'),
          button: onRideAgain == null ? null : l10n.rideAgainButton,
          onPressed: onRideAgain,
        ),
      },
    );
  }
}

class _Riding extends StatefulWidget {
  const _Riding({
    required this.startedAt,
    required this.timedOut,
    required this.onReturn,
  });

  final DateTime startedAt;
  final bool timedOut;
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
    final seconds = clock.now().difference(widget.startedAt).inSeconds;
    final minutes = (seconds / 60).ceil();
    final fare = DemoServer.unlockFare + DemoServer.farePerMinute * minutes;
    return _Message(
      icon: Icons.pedal_bike,
      title: l10n.ridingTitle(minutes),
      body: [
        l10n.ridingFare(l10n.fare(fare)),
        if (widget.timedOut) l10n.ridingTimedOut,
      ].join('\n\n'),
      button: l10n.returnButton,
      onPressed: widget.onReturn,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    this.body,
    this.icon,
    this.busy = false,
    this.button,
    this.onPressed,
    this.secondary,
    this.onSecondary,
  });

  final String title;
  final String? body;
  final IconData? icon;
  final bool busy;
  final String? button;
  final VoidCallback? onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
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
                Icon(icon, size: 56, color: primary),
              const SizedBox(height: 24),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 26,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              if (body case final body?)
                Text(body, style: const TextStyle(fontSize: 16, height: 1.5)),
              const Spacer(flex: 2),
            ]),
          ),
          if (button case final button?)
            FilledButton(onPressed: onPressed, child: Text(button)),
          if (secondary case final secondary?)
            Center(
              child: TextButton(onPressed: onSecondary, child: Text(secondary)),
            ),
        ],
      ),
    );
  }

  /// 글자를 키우거나 말이 긴 언어에서도 버튼은 늘 보이게 한다.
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
