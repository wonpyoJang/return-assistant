import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/design.dart';

import '../core/connection/connection.dart';
import '../core/result.dart';
import '../features/parking_log/ui/parking_score_bar.dart';
import '../features/place_search/application/state/chosen_place_notifier.dart';
import '../features/place_search/ui/place_bar.dart';
import '../features/return/application/state/late_notice_notifier.dart';
import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/return_parts.dart';
import '../features/return/application/state/return_state.dart';
import '../features/return/domain/value_object/server_answer.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import '../features/return/ui/answer/answer_bar.dart';
import '../features/return/ui/answer/notice_banner.dart';
import '../features/return/ui/camera/phone_camera.dart';
import '../features/return/ui/labels.dart';
import '../features/return/ui/return_view.dart';
import 'fake_ride.dart';
import 'router.dart';

/// 카메라와 AI 판정은 진짜, 대여와 결제는 가짜인 화면.
/// 의존성은 `assembly/`가 고른다.
class PhonePage extends ConsumerStatefulWidget {
  const PhonePage({super.key});

  @override
  ConsumerState<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends ConsumerState<PhonePage> {
  late final _feedback = ref.read(answerFeedbackProvider);
  late final _ride = ref.read(fakeRideProvider);
  late final StreamSubscription<ServerAnswer?> _answers;
  bool _connecting = true;
  Failure? _problem;
  ServerAnswer? _answer;

  @override
  void initState() {
    super.initState();
    _answers = _feedback.answers.listen(
      (answer) => setState(() => _answer = answer),
    );
    unawaited(_connect());
  }

  /// 처음 깨울 때 걸리는 시간을 사진을 보내기 전에 치른다.
  Future<void> _connect() async {
    setState(() => _connecting = true);
    final problem = await _feedback.connect();
    if (!mounted) return;
    setState(() {
      _connecting = false;
      _problem = problem;
    });
  }

  void _rideAgain() {
    _ride.newRide();
    ref.read(lateNoticeProvider.notifier).clear();
    ref.read(chosenPlaceProvider.notifier).clear();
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
    ref.listen(isOnlineProvider, (_, now) {
      if (now && !_connecting && _problem != null) unawaited(_connect());
    });
    final onBlack = ref.watch(returnProvider.select(_onBlack));
    final onDark = onBlack || Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion(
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
                    startedAt: _ride.rideStartedAt,
                    fareRule: FakeServer.fareRule,
                    camera: (step) => PhoneCamera(step: step),
                    onReportFault: _reportFault,
                    placeBar: PlaceBar(
                      onSearch: () => openPlaceSearch(context),
                    ),
                    scoreBar: ({required waiting}) => ParkingScoreBar(
                      waiting: waiting,
                      onOpen: () => openParkings(context),
                    ),
                    onRideAgain: _rideAgain,
                    lateIssue: seenIssue,
                  ),
                ),
                if (_answer case final answer?)
                  AnswerBar(
                    key: ObjectKey(answer),
                    answer: answer,
                    onOpinion: _feedback.saveOpinion,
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
