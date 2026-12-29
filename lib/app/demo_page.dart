import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme.dart';
import '../features/return/application/check_parking.dart';
import '../features/return/application/late_notice_cubit.dart';
import '../features/return/application/return_cubit.dart';
import '../features/return/domain/entity/parking_photo.dart';
import '../features/return/domain/service/return_policy.dart';
import '../features/return/domain/value_object/verdict.dart';
import '../features/return/infrastructure/device/device_draft_store.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import '../features/return/ui/answer/notice_banner.dart';
import '../features/return/ui/camera/camera_frame.dart';
import '../features/return/ui/labels.dart';
import '../features/return/ui/return_view.dart';
import 'control_panel.dart';
import 'street_scene.dart';

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _judge = FakeJudge();
  final _store = DeviceDraftStore();
  final _server = FakeServer();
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
      store: _store,
    );
    unawaited(cubit.resume());
    return cubit;
  }

  /// 앱이 꺼지면 늦은 답을 받을 수 없다. 실제 앱도 같다.
  void _toggleApp() {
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
    await _store.clear();
    if (!mounted) return;
    _late.clear();
    setState(() {
      if (!_appOpen) _late = LateNoticeCubit();
      _server
        ..newRide()
        ..network = Network.normal;
      _cubit = _openCubit();
      _appOpen = true;
    });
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
    final phone = _PhoneFrame(
      child: _appOpen
          ? BlocBuilder<LateNoticeCubit, ParkingIssue?>(
              bloc: _late,
              builder: (context, issue) => NoticeOverlay(
                issue: issue,
                builder: (seenIssue) => BlocProvider.value(
                  value: _cubit,
                  child: ReturnView(
                    startedAt: _server.rideStartedAt,
                    fareRule: FakeServer.fareRule,
                    onRideAgain: _newRide,
                    lateIssue: seenIssue,
                    camera: (step) => CameraFrame(
                      viewfinder: StreetScene(_judge.scene),
                      secondsLeft: step.secondsLeft,
                      covered: step.covered,
                      onShoot: () => step.onPhoto(
                        ParkingPhoto(ParkingPhoto.newId(clock.now())),
                      ),
                      onCloseGuide: step.onCloseGuide,
                      onCancel: step.onCancel,
                    ),
                  ),
                ),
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
      color: CameraColors.backdrop,
      child: Center(
        child: Text(
          AppLocalizations.of(context).demoAppClosed,
          style: const TextStyle(color: Colors.white70, fontSize: 16),
        ),
      ),
    );
  }
}
