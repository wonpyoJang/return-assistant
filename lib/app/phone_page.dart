import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../application/check_parking.dart';
import '../data/demo_world.dart';
import '../data/device_draft_store.dart';
import '../data/phone_notice.dart';
import '../data/server_judge.dart';
import '../domain/return_policy.dart';
import '../l10n/labels.dart';
import '../ui/answer_bar.dart';
import '../ui/notice_banner.dart';
import '../ui/phone_camera.dart';
import '../ui/return_cubit.dart';
import '../ui/return_state.dart';
import '../ui/return_view.dart';
import '../ui/theme.dart';

/// 카메라와 AI 판정은 진짜, 대여와 결제는 가짜인 화면.
class PhonePage extends StatefulWidget {
  const PhonePage({required this.judge, super.key});
  final ServerJudge judge;

  @override
  State<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends State<PhonePage> {
  final _store = DeviceDraftStore();
  final _server = DemoServer(rideStartedAt: _rideStart());
  late AppLocalizations _l10n;
  late final _notice = PhoneNotice(
    (issue) => (title: _l10n.issueTitle(issue), body: _l10n.issueLate(issue)),
  );
  late ReturnCubit _cubit = _openCubit();
  bool? _connected;

  static DateTime _rideStart() =>
      clock.now().subtract(const Duration(minutes: 12, seconds: 30));

  @override
  void initState() {
    super.initState();
    unawaited(_connect());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _l10n = AppLocalizations.of(context);
  }

  /// 처음 깨울 때 걸리는 시간을 사진을 보내기 전에 치른다.
  Future<void> _connect() async {
    setState(() => _connected = null);
    final connected = await widget.judge.reachable();
    if (mounted) setState(() => _connected = connected);
  }

  ReturnCubit _openCubit() {
    final cubit = ReturnCubit(
      checkParking: CheckParking(
        judge: widget.judge,
        policy: () => const ReturnPolicy(),
        notice: _notice,
      ),
      server: ReportingServer(_server, widget.judge),
      store: _store,
    );
    unawaited(cubit.resume());
    return cubit;
  }

  Future<void> _rideAgain() async {
    await _cubit.close();
    if (!mounted) return;
    widget.judge.lastAnswer.value = null;
    _notice.inApp.value = null;
    setState(() {
      _server.newRide(_rideStart());
      _cubit = _openCubit();
    });
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    widget.judge.close();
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
      body: ValueListenableBuilder(
        valueListenable: _notice.inApp,
        builder: (context, issue, _) => NoticeOverlay(
          issue: issue,
          builder: (seenIssue) => SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: BlocProvider.value(
                    value: _cubit,
                    child: ReturnView(
                      startedAt: _server.rideStartedAt,
                      fareRule: DemoServer.fareRule,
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
      ),
    );
  }

  Widget _status() {
    return ValueListenableBuilder(
      valueListenable: widget.judge.lastAnswer,
      builder: (context, answer, _) {
        if (answer != null) {
          return AnswerBar(
            key: ObjectKey(answer),
            answer: answer,
            onLabel: widget.judge.label,
          );
        }
        final theme = Theme.of(context);
        final server = switch (_connected) {
          null => _l10n.serverConnecting,
          true => _l10n.serverConnected,
          false => _l10n.serverDisconnected,
        };
        return Material(
          color: theme.colorScheme.surface,
          child: InkWell(
            onTap: _connected == false ? _connect : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 48,
                minWidth: double.infinity,
              ),
              child: Text(
                '$server\n${_l10n.notOfficialApp}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
