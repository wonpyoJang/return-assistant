import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lottie/lottie.dart';

import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/state/return_state.dart';
import '../l10n/generated/app_localizations.dart';

/// 켤 때 한 번 보이는 움직임. 첫 장면은 아이폰의 LaunchImage와 같아야 한다.
class SplashMotion {
  const SplashMotion._(this._composition);
  final LottieComposition _composition;

  static const size = 200.0;
  static const fade = Duration(milliseconds: 400);

  /// 그림의 가운데가 놓이는 높이. LaunchScreen.storyboard와 같아야 한다.
  static const height = 0.34;

  Duration get play => _composition.duration;

  /// 읽지 못하거나 1초를 넘기면 null이고, 스플래시 없이 앱을 연다.
  static Future<SplashMotion?> load({AssetBundle? bundle}) async {
    try {
      final file = AssetLottie('assets/app/motion/splash.json', bundle: bundle);
      return SplashMotion._(
        await file.load().timeout(const Duration(seconds: 1)),
      );
    } on Object catch (error) {
      log('스플래시를 읽지 못함', error: error);
      return null;
    }
  }
}

/// 앱을 켤 때 한 번만 보이게 모든 화면의 바깥에 둔다.
class AppSplash extends ConsumerWidget {
  const AppSplash({required this.motion, required this.child, super.key});
  final SplashMotion? motion;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Splash(
    motion: motion,
    wanted: ref.watch(returnProvider.select((state) => state is Riding)),
    child: child,
  );
}

/// [child]를 먼저 켜 두고 그 위를 잠깐 덮는다. 앱은 뒤에서 이미 돌고 있다.
class Splash extends StatefulWidget {
  const Splash({
    required this.motion,
    required this.wanted,
    required this.child,
    super.key,
  });

  final SplashMotion? motion;

  /// 하던 반납을 이어 가는 중이면 false. 덮지 않고 바로 보여 준다.
  final bool wanted;
  final Widget child;

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this);
  double _fadeFrom = 1;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final motion = widget.motion;
    if (motion == null || !widget.wanted || still) {
      _time.value = 1;
    } else if (!_started) {
      final whole = motion.play + SplashMotion.fade;
      _fadeFrom = motion.play.inMicroseconds / whole.inMicroseconds;
      _time
        ..duration = whole
        ..forward();
    }
    _started = true;
  }

  @override
  void didUpdateWidget(Splash old) {
    super.didUpdateWidget(old);
    if (!widget.wanted) _time.value = 1;
  }

  void _skip() {
    if (_time.value < _fadeFrom) _time.forward(from: _fadeFrom);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      if (widget.motion case final motion?)
        AnimatedBuilder(
          animation: _time,
          builder: (context, cover) =>
              _time.value == 1 ? const SizedBox.shrink() : cover!,
          child: FadeTransition(
            opacity: _time.drive(
              Tween(
                begin: 1.0,
                end: 0.0,
              ).chain(CurveTween(curve: Interval(_fadeFrom, 1))),
            ),
            child: ExcludeSemantics(
              child: GestureDetector(
                onTapDown: (_) => _skip(),
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: _Scene(
                    composition: motion._composition,
                    time: _time.drive(
                      CurveTween(curve: Interval(0, _fadeFrom)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _Scene extends StatelessWidget {
  const _Scene({required this.composition, required this.time});
  final LottieComposition composition;
  final Animation<double> time;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned(
            top: box.maxHeight * SplashMotion.height - SplashMotion.size / 2,
            left: 24,
            right: 24,
            child: Column(
              children: [
                Lottie(
                  composition: composition,
                  controller: time,
                  width: SplashMotion.size,
                  height: SplashMotion.size,
                ),
                FadeTransition(
                  opacity: time.drive(
                    CurveTween(curve: const Interval(0, 0.35)),
                  ),
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Column(
                      children: [
                        Text(
                          l10n.appTitle,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.splashLine,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
