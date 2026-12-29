import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:return_assistant/core/theme.dart';

import '../application/check_parking.dart';
import '../application/return_cubit.dart';
import '../application/return_state.dart';
import '../domain/fare_rule.dart';
import '../domain/parking_judge.dart';
import 'labels.dart';
import 'returned_view.dart';
import 'riding_view.dart';

/// `secondsLeft`가 없으면 촬영 안내를 읽는 중이거나 팝업에 가려져 있다.
typedef CameraStep = ({
  int? secondsLeft,
  bool covered,
  ValueChanged<ParkingPhoto> onPhoto,
  VoidCallback onCloseGuide,
  VoidCallback onCancel,
});

class ReturnView extends StatelessWidget {
  const ReturnView({
    required this.startedAt,
    required this.fareRule,
    required this.camera,
    this.onRideAgain,
    this.lateIssue,
    super.key,
  });

  final DateTime startedAt;
  final FareRule fareRule;
  final Widget Function(CameraStep step) camera;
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
        ),
        ReadingGuide() ||
        Shooting() ||
        NeedsMove() => _onCamera(context, state),
        Judging() => _Busy(
          title: l10n.judgingTitle,
          body: l10n.judgingBody(CheckParking.judgeTimeout.inSeconds),
        ),
        Sending(:final failures) when failures > 0 => ColoredBox(
          color: CameraColors.backdrop,
          child: _Popup(
            icon: Icons.cloud_off,
            title: l10n.sendFailedTitle,
            body: l10n.sendFailedBody,
            button: l10n.sendNowButton,
            onPressed: cubit.sendNow,
          ),
        ),
        Sending() => _Busy(title: l10n.sendingTitle),
        Returned() => ReturnedView(
          state: state,
          lateIssue: lateIssue,
          onDone: onRideAgain,
        ),
      },
    );
  }

  /// 안내를 닫거나 다시 찍을 때 카메라를 새로 켜느라 촬영 시간을 쓰지 않게
  /// 한다. 그래서 세 상태가 같은 카메라 위에 그려진다.
  Widget _onCamera(BuildContext context, ReturnState state) {
    final cubit = context.read<ReturnCubit>();
    final l10n = AppLocalizations.of(context);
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
          _Popup(
            icon: Icons.warning_rounded,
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

class _Busy extends StatelessWidget {
  const _Busy({required this.title, this.body});
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 24),
            MergeSemantics(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: texts.titleMedium,
                    ),
                    if (body case final body?) ...[
                      const SizedBox(height: 8),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 원본의 「주행 중 화면으로 돌아갑니다」 팝업과 같은 모양.
class _Popup extends StatelessWidget {
  const _Popup({
    required this.icon,
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
    this.secondary,
    this.onSecondary,
    this.aboutParking = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final String button;
  final VoidCallback onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  /// AI가 본 문제는 늦은 알림과 같은 노란색으로 말한다.
  final bool aboutParking;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final (ground, ink, quiet, picture) = aboutParking
        ? (
            NoticeColors.ground,
            NoticeColors.ink,
            NoticeColors.ink,
            NoticeColors.ink,
          )
        : (
            colors.surface,
            colors.onSurface,
            colors.onSurfaceVariant,
            HostColors.bolt,
          );
    return ColoredBox(
      color: CameraColors.popupScrim,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 14),
            decoration: BoxDecoration(
              color: ground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(icon, size: 52, color: picture),
                const SizedBox(height: 20),
                MergeSemantics(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: texts.titleLarge?.copyWith(color: ink),
                          // iOS처럼 이미 큰 제목은 본문보다 덜 키운다.
                          textScaler: MediaQuery.textScalerOf(
                            context,
                          ).clamp(maxScaleFactor: 2),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: texts.bodyMedium?.copyWith(color: quiet),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                FilledButton(
                  style: aboutParking ? noticeButton : null,
                  onPressed: onPressed,
                  child: Text(button, textAlign: TextAlign.center),
                ),
                if (secondary case final secondary?)
                  TextButton(
                    style: aboutParking
                        ? TextButton.styleFrom(foregroundColor: ink)
                        : null,
                    onPressed: onSecondary,
                    child: Text(secondary, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
