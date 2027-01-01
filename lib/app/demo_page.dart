import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:return_assistant/core/theme.dart';
import 'package:return_assistant/design/design.dart';
import 'package:return_assistant/features/place_search/application/state/chosen_place_notifier.dart';
import 'package:return_assistant/features/return/application/return_parts.dart';
import 'package:return_assistant/features/return/application/state/late_notice_notifier.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/domain/service/return_policy.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

import 'assembly/demo_parking_log.dart';
import 'assembly/demo_ride.dart';
import 'control_panel.dart';
import 'demo_ride_page.dart';
import 'landing.dart';
import 'router.dart';
import 'splash.dart';

/// 지어낸 번호.
const _sampleBike = 'A1234';

/// 휴대폰 그림 안에 [screen]을 그리고 옆에 조작판을 둔다.
class DemoPage extends StatefulWidget {
  const DemoPage({
    required this.server,
    required this.parts,
    required this.screen,
    this.splash,
    super.key,
  });
  final FakeServer server;

  /// 조작판이 바꾸지 않는 기능의 의존성.
  final List<Override> parts;

  /// 주소에 맞는 화면. 주행 화면이면 [DemoRide]다.
  final Widget screen;
  final SplashMotion? splash;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  final _judge = FakeJudge();
  late final _server = widget.server;
  RolloutStage _stage = RolloutStage.advise;
  Locale? _locale;
  Brightness? _brightness;

  late final _parts = [
    ...demoRide(judge: _judge, server: _server, stage: () => _stage),
    ...demoParkingLog(),
    ...widget.parts,
  ];

  /// 휴대폰 속 앱의 상태. 앱을 끄면 함께 버리고 null이 된다.
  late ProviderContainer? _app = _openApp();

  ProviderContainer _openApp() => ProviderContainer(overrides: _parts);

  /// 휴대폰의 카메라로 자전거의 QR을 찍은 것과 같다. 꺼진 앱도 켜진다.
  void _scan() {
    context.go('${AppPaths.bikes}/$_sampleBike');
    if (_app == null) _toggleApp();
  }

  /// 앱이 꺼지면 늦은 답을 받을 수 없다. 실제 앱도 같다.
  void _toggleApp() {
    final app = _app;
    if (app != null) goToRide(GoRouter.of(context));
    setState(() {
      app?.dispose();
      _app = app == null ? _openApp() : null;
    });
  }

  Future<void> _newRide() async {
    final app = _app ??= _openApp();
    // 하던 반납을 먼저 멈춰야 기록을 지운 뒤에 다시 남기지 않는다.
    app.invalidate(returnProvider);
    await app.read(draftRepositoryProvider).clear();
    if (!mounted) return;
    goToRide(GoRouter.of(context));
    setState(() {
      _server
        ..newRide()
        ..network = Network.normal;
      app.read(lateNoticeProvider.notifier).clear();
      app.read(chosenPlaceProvider.notifier).clear();
      app.invalidate(returnProvider);
    });
  }

  @override
  void dispose() {
    _app?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = appTheme(
      _brightness ?? MediaQuery.platformBrightnessOf(context),
      strong: MediaQuery.highContrastOf(context),
    );
    final phone = _PhoneFrame(
      child: switch (_app) {
        final app? => UncontrolledProviderScope(
          container: app,
          child: AppSplash(
            motion: widget.splash,
            child: DemoWorld(
              judge: _judge,
              server: _server,
              onNewRide: _newRide,
              child: widget.screen,
            ),
          ),
        ),
        null => const _ClosedApp(),
      },
    );
    final panel = ControlPanel(
      judge: _judge,
      server: _server,
      stage: _stage,
      appOpen: _app != null,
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
      // 브라우저가 넓어도 앱은 휴대폰의 크기로 배치한다.
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          size: const Size(344, 704),
          padding: EdgeInsets.zero,
          viewPadding: EdgeInsets.zero,
          displayFeatures: const [],
        ),
        child: child,
      ),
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
