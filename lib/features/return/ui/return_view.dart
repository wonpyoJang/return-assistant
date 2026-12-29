import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:return_assistant/core/pictures.dart';
import 'package:return_assistant/core/theme.dart';

import '../application/check_parking.dart';
import '../application/return_cubit.dart';
import '../application/return_state.dart';
import '../domain/value_object/fare_rule.dart';
import '../domain/value_object/verdict.dart';
import 'camera/camera_step.dart';
import 'labels.dart';
import 'parts/busy.dart';
import 'parts/popup.dart';
import 'returned/returned_view.dart';
import 'riding/riding_view.dart';

class ReturnView extends StatelessWidget {
  const ReturnView({
    required this.startedAt,
    required this.fareRule,
    required this.camera,
    required this.onReportFault,
    this.onRideAgain,
    this.lateIssue,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final Widget Function(CameraStep step) camera;
  final VoidCallback onReportFault;
  final VoidCallback? onRideAgain;

  /// 반납이 끝난 뒤 온 답이 알린 문제.
  final ParkingIssue? lateIssue;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReturnCubit>();
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ReturnCubit, ReturnState>(
      listenWhen: (before, now) => before.runtimeType != now.runtimeType,
      listener: (_, state) => _vibrate(state),
      builder: (context, state) => switch (state) {
        Riding(:final stopped) => RidingView(
          startedAt: startedAt,
          fareRule: fareRule,
          stopped: stopped,
          onReturn: cubit.pressReturn,
          onReportFault: onReportFault,
        ),
        ReadingGuide() ||
        Shooting() ||
        NeedsMove() => _CameraStage(state: state, camera: camera),
        Judging() => Busy(
          title: l10n.judgingTitle,
          body: l10n.judgingBody(CheckParking.judgeTimeout.inSeconds),
        ),
        Sending(:final failures) when failures > 0 => ColoredBox(
          color: CameraColors.backdrop,
          child: Popup(
            picture: const Icon(Icons.cloud_off),
            title: l10n.sendFailedTitle,
            body: l10n.sendFailedBody,
            button: l10n.sendNowButton,
            onPressed: cubit.sendNow,
          ),
        ),
        Sending() => Busy(title: l10n.sendingTitle),
        Returned() => ReturnedView(
          state: state,
          lateIssue: lateIssue,
          onDone: onRideAgain,
        ),
      },
    );
  }
}

/// 안내를 닫거나 다시 찍을 때 카메라를 새로 켜느라 촬영 시간을 쓰지 않게
/// 한다. 그래서 세 상태가 같은 카메라 위에 그려진다.
class _CameraStage extends StatelessWidget {
  const _CameraStage({required this.state, required this.camera});
  final ReturnState state;
  final Widget Function(CameraStep step) camera;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReturnCubit>();
    final l10n = AppLocalizations.of(context);
    final state = this.state;
    final covered = state is NeedsMove;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: covered,
          child: ExcludeSemantics(
            excluding: covered,
            child: camera((
              secondsLeft: state is Shooting ? state.secondsLeft : null,
              covered: covered,
              onPhoto: cubit.takePhoto,
              onCloseGuide: cubit.closeGuide,
              onCancel: cubit.cancel,
            )),
          ),
        ),
        if (state case NeedsMove(:final issue, :final canSkip))
          Popup(
            picture: const WarningSign(),
            title: l10n.issueTitle(issue),
            body:
                '${l10n.issueGuide(issue)}\n'
                '${issue.needsMove ? l10n.moveFarePaused : l10n.retakeFarePaused}',
            button: issue.needsMove
                ? l10n.movedRetakeButton
                : l10n.retakeButton,
            onPressed: cubit.retake,
            secondary: canSkip ? l10n.returnAnywayButton : null,
            onSecondary: cubit.skipMove,
            aboutParking: true,
          ),
      ],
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
