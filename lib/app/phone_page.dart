import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/result.dart';
import '../core/theme.dart';
import '../features/return/application/check_parking.dart';
import '../features/return/application/return_cubit.dart';
import '../features/return/application/return_state.dart';
import '../features/return/data/fake/fake_world.dart';
import '../features/return/domain/late_notice.dart';
import '../features/return/domain/parking_judge.dart';
import '../features/return/domain/return_draft.dart';
import '../features/return/domain/return_policy.dart';
import '../features/return/domain/return_server.dart';
import '../features/return/domain/server_answer.dart';
import '../features/return/ui/answer_bar.dart';
import '../features/return/ui/labels.dart';
import '../features/return/ui/notice_banner.dart';
import '../features/return/ui/phone_camera.dart';
import '../features/return/ui/return_view.dart';

/// 카메라와 AI 판정은 진짜, 대여와 결제는 가짜인 화면.
/// 부품은 `main_phone.dart`가 골라 넘긴다. 여기서 만들지 않는다.
class PhonePage extends StatefulWidget {
  const PhonePage({
    required this.judge,
    required this.feedback,
    required this.ride,
    required this.server,
    required this.store,
    required this.notice,
    super.key,
  });

  final ParkingJudge judge;
  final AnswerFeedback feedback;

  /// 대여는 진짜가 없어 「새로 타기」까지 가짜가 맡는다.
  final FakeServer ride;
  final ReturnServer server;
  final DraftStore store;
  final LateNotice notice;

  @override
  State<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends State<PhonePage> implements LateNotice {
  late final StreamSubscription<ServerAnswer?> _answers;
  late ReturnCubit _cubit = _openCubit();
  bool _connecting = true;
  Failure? _problem;
  ServerAnswer? _answer;
  ParkingIssue? _lateIssue;

  @override
  void initState() {
    super.initState();
    _answers = widget.feedback.answers.listen(
      (answer) => setState(() => _answer = answer),
    );
    unawaited(_connect());
  }

  /// 새 사진을 보면 앞 반납의 알림은 이 반납의 것으로 읽히므로 치운다.
  @override
  void waitFor(String photoId) {
    if (_lateIssue != null) setState(() => _lateIssue = null);
    widget.notice.waitFor(photoId);
  }

  @override
  void prepare() => widget.notice.prepare();

  /// 시스템 알림을 거절한 사람도 앱에서는 본다.
  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    if (issue != null && mounted) setState(() => _lateIssue = issue);
    widget.notice.finish(photoId, issue: issue);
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

  ReturnCubit _openCubit() {
    final cubit = ReturnCubit(
      checkParking: CheckParking(
        judge: widget.judge,
        policy: () => const ReturnPolicy(),
        notice: this,
      ),
      server: widget.server,
      store: widget.store,
    );
    unawaited(cubit.resume());
    return cubit;
  }

  Future<void> _rideAgain() async {
    await _cubit.close();
    if (!mounted) return;
    setState(() {
      _answer = null;
      _lateIssue = null;
      widget.ride.newRide();
      _cubit = _openCubit();
    });
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    unawaited(_answers.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReturnCubit, ReturnState>(
      bloc: _cubit,
      buildWhen: (before, now) => _onBlack(before) != _onBlack(now),
      builder: (context, state) => _onBlack(state)
          ? AnnotatedRegion(
              value: SystemUiOverlayStyle.light,
              child: _page(CameraColors.backdrop),
            )
          : _page(null),
    );
  }

  /// 카메라와 팝업은 상태 표시줄까지 검게 잇는다.
  static bool _onBlack(ReturnState state) => switch (state) {
    ReadingGuide() || Shooting() || NeedsMove() => true,
    Sending(:final failures) => failures > 0,
    Riding() || Judging() || Returned() => false,
  };

  Widget _page(Color? background) {
    return Scaffold(
      backgroundColor: background,
      body: NoticeOverlay(
        issue: _lateIssue,
        builder: (seenIssue) => SafeArea(
          child: Column(
            children: [
              Expanded(
                child: BlocProvider.value(
                  value: _cubit,
                  child: ReturnView(
                    startedAt: widget.ride.rideStartedAt,
                    fareRule: FakeServer.fareRule,
                    camera: (step) => PhoneCamera(step: step),
                    onRideAgain: _rideAgain,
                    lateIssue: seenIssue,
                  ),
                ),
              ),
              _status(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _status() {
    final l10n = AppLocalizations.of(context);
    final answer = _answer;
    if (answer != null) {
      return AnswerBar(
        key: ObjectKey(answer),
        answer: answer,
        onLabel: widget.feedback.label,
      );
    }
    final theme = Theme.of(context);
    final server = switch (_problem) {
      _ when _connecting => l10n.serverConnecting,
      null => l10n.serverConnected,
      final problem => l10n.serverDisconnected(l10n.failure(problem)),
    };
    return Material(
      color: theme.colorScheme.surface,
      child: InkWell(
        onTap: _connecting || _problem == null ? null : _connect,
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
