import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import '../core/result.dart';
import '../features/return/application/late_notice_notifier.dart';
import '../features/return/application/return_notifier.dart';
import '../features/return/application/return_parts.dart';
import '../features/return/application/return_state.dart';
import '../features/return/domain/interface/port/answer_feedback.dart';
import '../features/return/domain/interface/repository/draft_repository.dart';
import '../features/return/domain/interface/port/late_notice.dart';
import '../features/return/domain/interface/port/parking_judge.dart';
import '../features/return/domain/interface/port/return_server.dart';
import '../features/return/domain/value_object/server_answer.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import '../features/return/ui/answer/answer_bar.dart';
import '../features/return/ui/answer/notice_banner.dart';
import '../features/return/ui/camera/phone_camera.dart';
import '../features/return/ui/labels.dart';
import '../features/return/ui/return_view.dart';
import 'router.dart';
import 'splash.dart';

/// 카메라와 AI 판정은 진짜, 대여와 결제는 가짜인 화면.
/// 부품은 `main_phone.dart`가 골라 넘긴다. 여기서 만들지 않는다.
class PhonePage extends StatelessWidget {
  const PhonePage({
    required this.judge,
    required this.feedback,
    required this.ride,
    required this.server,
    required this.drafts,
    required this.notice,
    this.splash,
    super.key,
  });

  final ParkingJudge judge;
  final AnswerFeedback feedback;

  /// 대여는 진짜가 없어 「새로 타기」까지 가짜가 맡는다.
  final FakeServer ride;
  final ReturnServer server;
  final DraftRepository drafts;
  final LateNotice notice;
  final SplashMotion? splash;

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [
      parkingJudgeProvider.overrideWithValue(judge),
      returnServerProvider.overrideWithValue(server),
      draftRepositoryProvider.overrideWithValue(drafts),
      deviceNoticeProvider.overrideWithValue(notice),
    ],
    child: _PhoneRide(feedback: feedback, ride: ride, splash: splash),
  );
}

class _PhoneRide extends ConsumerStatefulWidget {
  const _PhoneRide({
    required this.feedback,
    required this.ride,
    required this.splash,
  });
  final AnswerFeedback feedback;
  final FakeServer ride;
  final SplashMotion? splash;

  @override
  ConsumerState<_PhoneRide> createState() => _PhoneRideState();
}

class _PhoneRideState extends ConsumerState<_PhoneRide> {
  late final StreamSubscription<ServerAnswer?> _answers;
  bool _connecting = true;
  Failure? _problem;
  ServerAnswer? _answer;

  @override
  void initState() {
    super.initState();
    _answers = widget.feedback.answers.listen(
      (answer) => setState(() => _answer = answer),
    );
    unawaited(_connect());
  }

  /// 처음 깨울 때 걸리는 시간을 사진을 보내기 전에 치른다.
  Future<void> _connect() async {
    setState(() => _connecting = true);
    final problem = await widget.feedback.connect();
    if (!mounted) return;
    setState(() {
      _connecting = false;
      _problem = problem;
    });
  }

  void _rideAgain() {
    widget.ride.newRide();
    ref.read(lateNoticeProvider.notifier).clear();
    ref.invalidate(returnProvider);
    setState(() => _answer = null);
  }

  Future<void> _reportFault() async {
    final stopRiding = await openFaultReport(context);
    if (stopRiding && mounted) {
      await ref.read(returnProvider.notifier).pressReturn();
    }
  }

  @override
  void dispose() {
    unawaited(_answers.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onBlack = ref.watch(returnProvider.select(_onBlack));
    final onDark = onBlack || Theme.of(context).brightness == Brightness.dark;
    return Splash(
      motion: widget.splash,
      wanted: ref.watch(returnProvider.select((state) => state is Riding)),
      child: AnnotatedRegion(
        value: onDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: onBlack ? DesignColors.camera : null,
          body: NoticeOverlay(
            issue: ref.watch(lateNoticeProvider),
            builder: (seenIssue) => SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: ReturnView(
                      startedAt: widget.ride.rideStartedAt,
                      fareRule: FakeServer.fareRule,
                      camera: (step) => PhoneCamera(step: step),
                      onReportFault: _reportFault,
                      onRideAgain: _rideAgain,
                      lateIssue: seenIssue,
                    ),
                  ),
                  if (_answer case final answer?)
                    AnswerBar(
                      key: ObjectKey(answer),
                      answer: answer,
                      onLabel: widget.feedback.label,
                    )
                  else
                    _ServerStatus(
                      connecting: _connecting,
                      problem: _problem,
                      onRetry: _connect,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 카메라와 팝업은 상태 표시줄까지 검게 잇는다.
  static bool _onBlack(ReturnState state) => switch (state) {
    ReadingGuide() || Shooting() || NeedsMove() => true,
    Sending(:final failures) => failures > 0,
    Riding() || Judging() || Returned() => false,
  };
}

class _ServerStatus extends StatelessWidget {
  const _ServerStatus({
    required this.connecting,
    required this.problem,
    required this.onRetry,
  });
  final bool connecting;
  final Failure? problem;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final server = switch (problem) {
      _ when connecting => l10n.serverConnecting,
      null => l10n.serverConnected,
      final problem => l10n.serverDisconnected(l10n.failure(problem)),
    };
    return Material(
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: connecting || problem == null ? null : onRetry,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: 48,
            minWidth: double.infinity,
          ),
          child: Text(
            '$server\n${l10n.notOfficialApp}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
