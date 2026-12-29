import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../application/check_parking.dart';
import '../data/demo_world.dart';
import '../data/device_draft_store.dart';
import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';
import '../domain/return_policy.dart';
import '../l10n/labels.dart';
import '../ui/camera_frame.dart';
import '../ui/notice_banner.dart';
import '../ui/return_cubit.dart';
import '../ui/return_view.dart';
import '../ui/theme.dart';
import 'control_panel.dart';
import 'street_scene.dart';

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> implements LateNotice {
  final _judge = DemoJudge();
  final _store = DeviceDraftStore();
  final _server = DemoServer(rideStartedAt: _rideStart());
  RolloutStage _stage = RolloutStage.advise;
  bool _appOpen = true;
  Locale? _locale;
  Brightness? _brightness;
  ParkingIssue? _notice;
  late ReturnCubit _cubit = _openCubit();

  static DateTime _rideStart() =>
      clock.now().subtract(const Duration(minutes: 12, seconds: 30));

  ReturnCubit _openCubit() {
    final cubit = ReturnCubit(
      checkParking: CheckParking(
        judge: _judge,
        policy: () => ReturnPolicy(stage: _stage),
        notice: this,
      ),
      server: _server,
      store: _store,
    );
    unawaited(cubit.resume());
    return cubit;
  }

  @override
  void waitFor(String photoId) {}

  @override
  void prepare() {}

  /// 앱이 꺼지면 늦은 답을 받을 수 없다. 실제 앱도 같다.
  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    if (issue == null || !mounted || !_appOpen) return;
    setState(() => _notice = issue);
  }

  void _toggleApp() {
    setState(() {
      if (_appOpen) {
        unawaited(_cubit.close());
      } else {
        _cubit = _openCubit();
      }
      _appOpen = !_appOpen;
    });
  }

  Future<void> _newRide() async {
    await _cubit.close();
    await _store.clear();
    if (!mounted) return;
    setState(() {
      _server
        ..newRide(_rideStart())
        ..network = Network.normal;
      _cubit = _openCubit();
      _appOpen = true;
      _notice = null;
    });
  }

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = appTheme(
      _brightness ?? MediaQuery.platformBrightnessOf(context),
    );
    final phone = _PhoneFrame(
      notice: switch (_notice) {
        final issue? => NoticeBanner(
          issue,
          onClose: () => setState(() => _notice = null),
        ),
        null => null,
      },
      child: _appOpen
          ? BlocProvider.value(
              value: _cubit,
              child: ReturnView(
                startedAt: _server.rideStartedAt,
                fareRule: DemoServer.fareRule,
                onRideAgain: _newRide,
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
  const _PhoneFrame({required this.child, this.notice});
  final Widget child;
  final Widget? notice;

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
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (notice case final notice?)
            Positioned(top: 12, left: 12, right: 12, child: notice),
        ],
      ),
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
