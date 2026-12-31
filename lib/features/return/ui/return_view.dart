import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/core/screen_slide.dart';
import 'package:return_assistant/core/sound/sound.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/components/popup.dart';
import 'package:return_assistant/design/components/warning_sign.dart';
import 'package:return_assistant/design/layouts/waiting_layout.dart';

import '../application/use_case/check_parking.dart';
import '../application/state/return_notifier.dart';
import '../application/state/return_state.dart';
import '../domain/value_object/fare_rule.dart';
import '../domain/value_object/verdict.dart';
import 'camera/camera_step.dart';
import 'dart:async';
import 'labels.dart';
import 'parts/busy_pictures.dart';
import 'parts/pictures.dart';
import 'returned/returned_view.dart';
import 'riding/riding_view.dart';

/// 안드로이드에서 뒤로 가면 촬영하던 반납만 그만둔다. 판정이나 전송 중에는
/// 앱 밖으로 나가지 않는다.
class ReturnView extends ConsumerWidget {
  const ReturnView({
    required this.startedAt,
    required this.fareRule,
    required this.camera,
    required this.onReportFault,
    this.placeBar,
    this.scoreBar,
    this.onRideAgain,
    this.lateIssue,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final Widget Function(CameraStep step) camera;
  final VoidCallback onReportFault;

  /// 주행 카드 아래에 끼울 다른 기능의 한 줄.
  final Widget? placeBar;

  /// 반납 완료 화면의 AI 답 아래에 끼울 다른 기능의 한 줄. 늦은 답을 기다리는
  /// 중인지 알려 준다.
  final Widget Function({required bool waiting})? scoreBar;
  final VoidCallback? onRideAgain;

  /// 반납이 끝난 뒤 온 답이 알린 문제.
  final ParkingIssue? lateIssue;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(returnProvider);
    final notifier = ref.watch(returnProvider.notifier);
    final l10n = AppLocalizations.of(context);
    ref.listen(returnProvider, (before, now) {
      final praised = _praised(now) && !_praised(before);
      if (before.runtimeType != now.runtimeType || praised) _vibrate(now);
      // 늦은 답은 앱을 내려 둔 사이에도 온다. 그때는 소리로 부르지 않는다.
      final seen = WidgetsBinding.instance.lifecycleState;
      if (praised && seen == AppLifecycleState.resumed) {
        ref.read(soundProvider).praise();
      }
    });
    return PopScope(
      canPop: state is Riding || state is Returned,
      onPopInvokedWithResult: (left, _) {
        if (!left) unawaited(notifier.cancel());
      },
      child: ScreenSwitcher(
        screen: _Step.of(state),
        change: _Step.change,
        child: _Ground(
          step: _Step.of(state),
          child: switch (state) {
            Riding(:final stopped) => RidingView(
              startedAt: startedAt,
              fareRule: fareRule,
              stopped: stopped,
              onReturn: notifier.pressReturn,
              onReportFault: onReportFault,
              placeBar: placeBar,
            ),
            ReadingGuide() ||
            Shooting() ||
            NeedsMove() => _CameraStage(state: state, camera: camera),
            Judging() => WaitingLayout(
              picture: const LookingPicture(),
              title: l10n.judgingTitle,
              body: l10n.judgingBody(CheckParking.judgeTimeout.inSeconds),
            ),
            Sending(:final failures) when failures > 0 => Popup(
              picture: const Icon(Icons.cloud_off),
              title: l10n.sendFailedTitle,
              body: l10n.sendFailedBody.split('\n'),
              button: l10n.sendNowButton,
              onPressed: notifier.sendNow,
            ),
            Sending() => WaitingLayout(
              picture: const LockingPicture(),
              title: l10n.sendingTitle,
            ),
            Returned() => ReturnedView(
              state: state,
              lateIssue: lateIssue,
              scoreBar: scoreBar?.call(waiting: state.waiting),
              onDone: onRideAgain,
            ),
          },
        ),
      ),
    );
  }
}

/// 이용자가 화면 하나로 느끼는 단위. 같은 화면 안의 상태는 하나로 묶는다.
enum _Step {
  riding,
  camera,
  loading,
  sendFailed,
  returned;

  static _Step of(ReturnState state) => switch (state) {
    Riding() => riding,
    ReadingGuide() || Shooting() || NeedsMove() => camera,
    Sending(:final failures) when failures > 0 => sendFailed,
    Judging() || Sending() => loading,
    Returned() => returned,
  };

  /// 로딩과 그 답은 기다리게 하지 않고 바로 보인다.
  static ScreenChange change(_Step before, _Step now) =>
      switch ((before, now)) {
        (_, riding) => ScreenChange.pop,
        (riding, camera) || (_, returned) => ScreenChange.push,
        _ => ScreenChange.cut,
      };
}

/// 밀릴 때 뒤 화면이 비치지 않게 상태 표시줄까지 바탕을 채운다.
class _Ground extends StatelessWidget {
  const _Ground({required this.step, required this.child});
  final _Step step;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: switch (step) {
      _Step.camera || _Step.sendFailed => DesignColors.camera,
      _Step.riding ||
      _Step.loading ||
      _Step.returned => Theme.of(context).colorScheme.surface,
    },
    child: SafeArea(bottom: false, child: child),
  );
}

/// 안내를 닫거나 다시 찍을 때 카메라를 새로 켜느라 촬영 시간을 쓰지 않게
/// 한다. 그래서 세 상태가 같은 카메라 위에 그려진다.
class _CameraStage extends ConsumerWidget {
  const _CameraStage({required this.state, required this.camera});
  final ReturnState state;
  final Widget Function(CameraStep step) camera;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.watch(returnProvider.notifier);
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
              onPhoto: notifier.takePhoto,
              onCloseGuide: notifier.closeGuide,
              onCancel: notifier.cancel,
            )),
          ),
        ),
        if (state case NeedsMove(:final issue, :final others, :final canSkip))
          Popup(
            picture: switch (_scene(issue)) {
              final scene? => IssuePicture(scene),
              null => const WarningSign(),
            },
            title: l10n.issueTitle(issue),
            body: [
              l10n.issueGuide(issue),
              if (others.isNotEmpty) l10n.issueOthers(others),
              l10n.issuePaused(issue),
            ],
            button: l10n.issueRetake(issue),
            onPressed: notifier.retake,
            secondary: canSkip ? l10n.returnAnywayButton : null,
            onSecondary: notifier.skipMove,
            warns: true,
          ),
      ],
    );
  }
}

/// 앱이 모르는 문제는 맞는 그림이 없어 null이다.
IssueScene? _scene(ParkingIssue issue) => switch (issue) {
  ParkingIssue.tactilePaving => IssueScene.tactile,
  ParkingIssue.crosswalk => IssueScene.crosswalk,
  ParkingIssue.road => IssueScene.road,
  ParkingIssue.fallen => IssueScene.fallen,
  ParkingIssue.noVehicle => IssueScene.missing,
  ParkingIssue.otherPlace ||
  ParkingIssue.otherPosture ||
  ParkingIssue.otherPhoto => null,
};

bool _praised(ReturnState? state) => state is Returned && state.praised;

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
