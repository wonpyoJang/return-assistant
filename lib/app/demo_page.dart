import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import '../core/connection/connection.dart';
import '../core/theme.dart';
import '../features/bike_check/application/bike_check_parts.dart';
import '../features/bike_check/infrastructure/fake/fake_bike_server.dart';
import '../features/fault_report/application/fault_report_parts.dart';
import '../features/fault_report/domain/interface/port/fault_server.dart';
import '../features/parking_log/application/parking_log_parts.dart';
import '../features/parking_log/infrastructure/fake/memory_parking_log.dart';
import '../features/place_search/application/place_search_parts.dart';
import '../features/parking_log/ui/parking_score_bar.dart';
import '../features/place_search/application/state/chosen_place_notifier.dart';
import '../features/place_search/domain/interface/repository/recent_words_repository.dart';
import '../features/place_search/infrastructure/fake/fake_place_server.dart';
import '../features/place_search/ui/place_bar.dart';
import '../features/return/application/state/late_notice_notifier.dart';
import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/return_parts.dart';
import '../features/return/domain/entity/parking_photo.dart';
import '../features/return/domain/interface/repository/draft_repository.dart';
import '../features/return/domain/service/return_policy.dart';
import '../features/return/infrastructure/fake/fake_world.dart';
import '../features/return/infrastructure/fake/no_notice.dart';
import '../features/return/ui/answer/notice_banner.dart';
import '../features/return/ui/camera/camera_frame.dart';
import '../features/return/ui/labels.dart';
import '../features/return/ui/return_view.dart';
import 'control_panel.dart';
import 'fake_ride.dart';
import 'landing.dart';
import 'parking_log_link.dart';
import 'router.dart';
import 'splash.dart';
import 'street_scene.dart';

/// 지어낸 번호.
const _sampleBike = 'A1234';

/// 휴대폰 그림 안에 [screen]을 그리고 옆에 조작판을 둔다.
class DemoPage extends StatefulWidget {
  const DemoPage({
    required this.server,
    required this.drafts,
    required this.faults,
    required this.recentWords,
    required this.screen,
    this.splash,
    super.key,
  });
  final FakeServer server;
  final DraftRepository drafts;
  final FaultServer faults;
  final RecentWordsRepository recentWords;

  /// 주소에 맞는 화면. 주행 화면이면 [DemoRide]다.
  final Widget screen;
  final SplashMotion? splash;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _judge = FakeJudge();
  final _parkings = MemoryParkingLog();
  late final _drafts = widget.drafts;
  late final _server = widget.server;
  RolloutStage _stage = RolloutStage.advise;
  bool _appOpen = true;
  Locale? _locale;
  Brightness? _brightness;

  /// 휴대폰 속 앱의 상태. 앱을 끄면 함께 버린다.
  late ProviderContainer _app = _openApp();

  ProviderContainer _openApp() => ProviderContainer(
    overrides: [
      parkingJudgeProvider.overrideWithValue(_judge),
      returnPolicyProvider.overrideWithValue(() => ReturnPolicy(stage: _stage)),
      returnServerProvider.overrideWithValue(_server),
      connectionProvider.overrideWithValue(_server),
      draftRepositoryProvider.overrideWithValue(_drafts),
      returnLogProvider.overrideWith(ParkingLogLink.new),
      parkingLogRepositoryProvider.overrideWithValue(_parkings),
      faultServerProvider.overrideWithValue(widget.faults),
      deviceNoticeProvider.overrideWithValue(const NoNotice()),
      fakeRideProvider.overrideWithValue(_server),
      recentWordsRepositoryProvider.overrideWithValue(widget.recentWords),
      placeServerProvider.overrideWithValue(
        FakePlaceServer(isOffline: () => _server.network == Network.offline),
      ),
      bikeServerProvider.overrideWithValue(
        FakeBikeServer(
          farePerMinute: fakeFarePerMinute,
          isOffline: () => _server.network == Network.offline,
        ),
      ),
    ],
  );

  /// 휴대폰의 카메라로 자전거의 QR을 찍은 것과 같다. 꺼진 앱도 켜진다.
  void _scan() {
    context.go('${AppPaths.bikes}/$_sampleBike');
    if (!_appOpen) _toggleApp();
  }

  /// 앱이 꺼지면 늦은 답을 받을 수 없다. 실제 앱도 같다.
  void _toggleApp() {
    if (_appOpen) goToRide(GoRouter.of(context));
    setState(() {
      if (_appOpen) {
        _app.dispose();
      } else {
        _app = _openApp();
      }
      _appOpen = !_appOpen;
    });
  }

  Future<void> _newRide() async {
    // 하던 반납을 먼저 멈춰야 기록을 지운 뒤에 다시 남기지 않는다.
    if (_appOpen) _app.invalidate(returnProvider);
    await _drafts.clear();
    if (!mounted) return;
    goToRide(GoRouter.of(context));
    setState(() {
      _server
        ..newRide()
        ..network = Network.normal;
      if (_appOpen) {
        _app.read(lateNoticeProvider.notifier).clear();
        _app.read(chosenPlaceProvider.notifier).clear();
        _app.invalidate(returnProvider);
      } else {
        _app = _openApp();
      }
      _appOpen = true;
    });
  }

  Future<void> _reportFault() async {
    final stopRiding = await openFaultReport(context);
    if (stopRiding && mounted) {
      await _app.read(returnProvider.notifier).pressReturn();
    }
  }

  @override
  void dispose() {
    if (_appOpen) _app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = appTheme(
      _brightness ?? MediaQuery.platformBrightnessOf(context),
    );
    final ride = Consumer(
      builder: (context, ref, _) => NoticeOverlay(
        issue: ref.watch(lateNoticeProvider),
        builder: (seenIssue) => ReturnView(
          startedAt: _server.rideStartedAt,
          fareRule: FakeServer.fareRule,
          onReportFault: _reportFault,
          placeBar: PlaceBar(onSearch: () => openPlaceSearch(context)),
          scoreBar: ({required waiting}) => ParkingScoreBar(
            waiting: waiting,
            onOpen: () => openParkings(context),
          ),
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
    );
    final phone = _PhoneFrame(
      child: _appOpen
          ? UncontrolledProviderScope(
              container: _app,
              child: AppSplash(
                motion: widget.splash,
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
      onScan: _scan,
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
