import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../design/tokens/colors.dart';
import '../design/tokens/motion.dart';

/// 화면이 바뀌는 움직임. 잰 값은 docs/design/motion.md에 있다.
const _curve = Curves.easeInOut;
const _coveredShift = Offset(-0.3, 0);

/// 들어올 때 오른쪽에서 밀려오고, 덮일 때 왼쪽으로 조금 밀리며 어두워진다.
class ScreenSlide extends StatelessWidget {
  const ScreenSlide({
    required this.enter,
    required this.cover,
    required this.child,
    this.followsFinger = false,
    super.key,
  });

  final Animation<double> enter;

  /// 다른 화면이 이 화면을 덮은 정도.
  final Animation<double> cover;

  /// 손가락으로 미는 동안에는 손가락과 같은 빠르기로 움직인다.
  final bool followsFinger;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: enter, child: child);
    }
    final curve = CurveTween(curve: followsFinger ? Curves.linear : _curve);
    final entering = enter.drive(curve);
    final covered = cover.drive(curve);
    return SlideTransition(
      position: entering.drive(Tween(begin: const Offset(1, 0), end: .zero)),
      child: SlideTransition(
        position: covered.drive(Tween(begin: .zero, end: _coveredShift)),
        child: DecoratedBoxTransition(
          position: DecorationPosition.foreground,
          decoration: covered.drive(
            DecorationTween(
              begin: const BoxDecoration(color: Colors.transparent),
              end: const BoxDecoration(color: DesignColors.covered),
            ),
          ),
          child: RepaintBoundary(child: child),
        ),
      ),
    );
  }
}

/// 주소로 여는 화면의 움직임. 아이폰에서는 가장자리를 밀어 돌아갈 수 있다.
class SlidePageTransitions extends PageTransitionsBuilder {
  const SlidePageTransitions();

  @override
  Duration get transitionDuration => Motion.slide;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => ScreenSlide(
    enter: animation,
    cover: secondaryAnimation,
    followsFinger: route.popGestureInProgress,
    child: Theme.of(context).platform == TargetPlatform.iOS
        // 미는 손짓만 빌린다. 멈춘 값을 넘겨 화면은 움직이지 않게 한다.
        ? CupertinoRouteTransitionMixin.buildPageTransitions(
            route,
            context,
            kAlwaysCompleteAnimation,
            kAlwaysDismissedAnimation,
            child,
          )
        : child,
  );
}

enum ScreenChange { push, pop, cut }

/// 주소가 바뀌지 않는 단계들을 화면처럼 바꾼다.
class ScreenSwitcher<T extends Object> extends StatefulWidget {
  const ScreenSwitcher({
    required this.screen,
    required this.change,
    required this.child,
    super.key,
  });

  /// 이 값이 바뀔 때만 화면이 바뀐 것으로 본다.
  final T screen;
  final ScreenChange Function(T before, T now) change;
  final Widget child;

  @override
  State<ScreenSwitcher<T>> createState() => _ScreenSwitcherState<T>();
}

class _ScreenSwitcherState<T extends Object> extends State<ScreenSwitcher<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time;

  /// 나가는 동안에는 마지막 모습 그대로 둔다.
  Widget? _leaving;
  bool _pushing = true;
  int _turn = 0;

  @override
  void initState() {
    super.initState();
    _time = AnimationController(vsync: this, duration: Motion.slide)
      ..addStatusListener((status) {
        if (status.isCompleted) setState(() => _leaving = null);
      });
  }

  @override
  void didUpdateWidget(ScreenSwitcher<T> old) {
    super.didUpdateWidget(old);
    if (widget.screen == old.screen) return;
    final change = widget.change(old.screen, widget.screen);
    _turn++;
    _time.stop();
    if (change == ScreenChange.cut) {
      _leaving = null;
      return;
    }
    _leaving = old.child;
    _pushing = change == ScreenChange.push;
    _time.forward(from: 0);
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leaving = _leaving;
    final moving = leaving != null;
    final current = _Screen(
      key: ValueKey(_turn),
      enter: moving && _pushing ? _time : kAlwaysCompleteAnimation,
      cover: moving && !_pushing
          ? ReverseAnimation(_time)
          : kAlwaysDismissedAnimation,
      moving: moving,
      child: widget.child,
    );
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (moving && !_pushing) current,
          if (leaving != null)
            _Screen(
              key: ValueKey(_turn - 1),
              enter: _pushing
                  ? kAlwaysCompleteAnimation
                  : ReverseAnimation(_time),
              cover: _pushing ? _time : kAlwaysDismissedAnimation,
              moving: true,
              leaving: true,
              child: leaving,
            ),
          if (!moving || _pushing) current,
        ],
      ),
    );
  }
}

class _Screen extends StatelessWidget {
  const _Screen({
    required this.enter,
    required this.cover,
    required this.moving,
    required this.child,
    this.leaving = false,
    super.key,
  });

  final Animation<double> enter;
  final Animation<double> cover;

  /// 움직이는 화면을 누르면 엉뚱한 버튼이 눌린다.
  final bool moving;
  final bool leaving;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: moving,
    child: ExcludeFocus(
      excluding: leaving,
      child: ExcludeSemantics(
        excluding: leaving,
        child: ScreenSlide(enter: enter, cover: cover, child: child),
      ),
    ),
  );
}
