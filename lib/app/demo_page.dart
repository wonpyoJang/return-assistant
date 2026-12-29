import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import '../core/theme.dart';
import '../features/return/application/check_parking.dart';
import '../features/return/application/late_notice_cubit.dart';
import '../features/return/application/return_cubit.dart';
import '../features/return/application/return_state.dart';
import '../features/return/domain/entity/parking_photo.dart';
import '../features/return/domain/interface/repository/draft_repository.dart';
import '../features/return/domain/service/return_policy.dart';
import '../features/return/domain/value_object/verdict.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import '../features/return/ui/answer/notice_banner.dart';
import '../features/return/ui/camera/camera_frame.dart';
import '../features/return/ui/labels.dart';
import '../features/return/ui/return_view.dart';
import 'control_panel.dart';
import 'router.dart';
import 'splash.dart';
import 'street_scene.dart';

/// 휴대폰 그림 안에 [screen]을 그리고 옆에 조작판을 둔다.
class DemoPage extends StatefulWidget {
  const DemoPage({
    required this.server,
    required this.drafts,
    required this.screen,
    this.splash,
    super.key,
  });
  final FakeServer server;
  final DraftRepository drafts;

  /// 주소에 맞는 화면. 주행 화면이면 [DemoRide]다.
  final Widget screen;
  final SplashMotion? splash;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _judge = FakeJudge();
  late final _drafts = widget.drafts;
  late final _server = widget.server;
  RolloutStage _stage = RolloutStage.advise;
  bool _appOpen = true;
  Locale? _locale;
  Brightness? _brightness;
  var _late = LateNoticeCubit();
  late ReturnCubit _cubit = _openCubit();

  ReturnCubit _openCubit() {
    final cubit = ReturnCubit(
      checkParking: CheckParking(
        judge: _judge,
        policy: () => ReturnPolicy(stage: _stage),
        notice: _late,
      ),
      server: _server,
      drafts: _drafts,
    );
    unawaited(cubit.resume());
    return cubit;
  }

  /// 앱이 꺼지면 늦은 답을 받을 수 없다. 실제 앱도 같다.
  void _toggleApp() {
    context.go(AppPaths.ride);
    setState(() {
      if (_appOpen) {
        unawaited(_cubit.close());
        unawaited(_late.close());
      } else {
        _late = LateNoticeCubit();
        _cubit = _openCubit();
      }
      _appOpen = !_appOpen;
    });
  }

  Future<void> _newRide() async {
    await _cubit.close();
    await _drafts.clear();
    if (!mounted) return;
    _late.clear();
    context.go(AppPaths.ride);
    setState(() {
      if (!_appOpen) _late = LateNoticeCubit();
      _server
        ..newRide()
        ..network = Network.normal;
      _cubit = _openCubit();
      _appOpen = true;
    });
  }

  Future<void> _reportFault() async {
    final stopRiding = await openFaultReport(context);
    if (stopRiding && mounted) await _cubit.pressReturn();
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    unawaited(_late.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = appTheme(
      _brightness ?? MediaQuery.platformBrightnessOf(context),
    );
    final ride = BlocBuilder<LateNoticeCubit, ParkingIssue?>(
      bloc: _late,
      builder: (context, issue) => NoticeOverlay(
        issue: issue,
        builder: (seenIssue) => BlocProvider.value(
          value: _cubit,
          child: ReturnView(
            startedAt: _server.rideStartedAt,
            fareRule: FakeServer.fareRule,
            onReportFault: _reportFault,
            onRideAgain: _newRide,
            lateIssue: seenIssue,
            camera: (step) => CameraFrame(
              viewfinder: StreetScene(_judge.scene),
              secondsLeft: step.secondsLeft,
              covered: step.covered,
              onShoot: () =>
                  step.onPhoto(ParkingPhoto(ParkingPhoto.newId(clock.now()))),
              onCloseGuide: step.onCloseGuide,
              onCancel: step.onCancel,
            ),
          ),
        ),
      ),
    );
    final phone = _PhoneFrame(
      child: _appOpen
          ? BlocSelector<ReturnCubit, ReturnState, bool>(
              bloc: _cubit,
              selector: (state) => state is Riding,
              builder: (_, riding) => Splash(
                motion: widget.splash,
                wanted: riding,
                child: _RideScope(ride: ride, child: widget.screen),
              ),
            )
          : const _ClosedApp(),
    );
    final panel = ControlPanel(
      judge: _judge,
      server: _server,
      stage: _stage,
      appOpen: _appOpen,
      onLocale: (locale) => setState(() => _locale = locale),
      onBrightness: (v) => setState(() => _brightness = v),
      onStage: (stage) => setState(() => _stage = stage),
      onChanged: () => setState(() {}),
      onToggleApp: _toggleApp,
      onNewRide: _newRide,
    );
    final page = Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerHigh,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final children = [
              phone,
              const SizedBox.square(dimension: 32),
              SizedBox(width: 380, child: panel),
            ];
            final wide = box.maxWidth >= 860;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: wide
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: children,
                      )
                    : Column(children: children),
              ),
            );
          },
        ),
      ),
    );
    return Localizations.override(
      context: context,
      locale: _locale,
      child: Theme(data: theme, child: page),
    );
  }
}

/// 주행 화면은 주소표가 만들지만 내용은 조작판을 든 [DemoPage]가 정한다.
class DemoRide extends StatelessWidget {
  const DemoRide({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: context.dependOnInheritedWidgetOfExactType<_RideScope>()!.ride,
  );
}

class _RideScope extends InheritedWidget {
  const _RideScope({required this.ride, required super.child});
  final Widget ride;

  /// 조작판을 만질 때마다 다시 그린다.
  @override
  bool updateShouldNotify(_RideScope old) => ride != old.ride;
}

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 360,
      height: 720,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(36),
        border: Border.all(color: colors.inverseSurface, width: 8),
      ),
      child: child,
    );
  }
}

class _ClosedApp extends StatelessWidget {
  const _ClosedApp();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: DesignColors.camera,
      child: Center(
        child: Text(
          AppLocalizations.of(context).demoAppClosed,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ),
    );
  }
}
