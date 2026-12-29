import 'dart:math';

import 'package:flutter/material.dart';

const _side = 76.0;

/// 촬영 틀 안의 자전거를 선이 훑는다. AI가 사진을 보는 동안 보인다.
class LookingPicture extends StatelessWidget {
  const LookingPicture({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _Loop(
      period: const Duration(milliseconds: 1800),
      still: 0.25,
      painter: (time) =>
          _LookingPainter(time, frame: colors.onSurface, line: colors.tertiary),
      child: Icon(Icons.pedal_bike, size: 48, color: colors.onSurfaceVariant),
    );
  }
}

/// 기울어 열린 자물쇠가 바로 서며 잠긴다. 반납을 보내는 동안 보인다.
class LockingPicture extends StatelessWidget {
  const LockingPicture({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _Loop(
      period: const Duration(milliseconds: 1600),
      still: 0.5,
      painter: (time) => _LockPainter(
        time,
        shackle: colors.onSurface,
        body: colors.onSurfaceVariant,
        keyhole: colors.surface,
      ),
    );
  }
}

/// 「동작 줄이기」를 켜면 [still]에서 멈춘 그림을 보인다.
class _Loop extends StatefulWidget {
  const _Loop({
    required this.period,
    required this.still,
    required this.painter,
    this.child,
  });
  final Duration period;
  final double still;
  final CustomPainter Function(Animation<double> time) painter;
  final Widget? child;

  @override
  State<_Loop> createState() => _LoopState();
}

class _LoopState extends State<_Loop> with SingleTickerProviderStateMixin {
  late final AnimationController _time;

  @override
  void initState() {
    super.initState();
    _time = AnimationController(vsync: this, duration: widget.period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = widget.still;
    } else if (!_time.isAnimating) {
      _time.repeat();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      foregroundPainter: widget.painter(_time),
      child: SizedBox.square(
        dimension: _side,
        child: Center(child: widget.child),
      ),
    ),
  );
}

class _LookingPainter extends CustomPainter {
  _LookingPainter(this.time, {required this.frame, required this.line})
    : super(repaint: time);
  final Animation<double> time;
  final Color frame;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    const corner = 18.0;
    final brush = Paint()
      ..color = frame
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final mark = Path()
      ..moveTo(2, corner)
      ..lineTo(2, 8)
      ..arcToPoint(const Offset(8, 2), radius: const Radius.circular(6))
      ..lineTo(corner, 2);
    for (var turn = 0; turn < 4; turn++) {
      canvas
        ..drawPath(mark, brush)
        ..translate(size.width, 0)
        ..rotate(pi / 2);
    }
    final y = size.height / 2 - cos(time.value * 2 * pi) * 26;
    canvas.drawLine(
      Offset(10, y),
      Offset(size.width - 10, y),
      brush
        ..color = line
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_LookingPainter old) =>
      frame != old.frame || line != old.line;
}

class _LockPainter extends CustomPainter {
  _LockPainter(
    this.time, {
    required this.shackle,
    required this.body,
    required this.keyhole,
  }) : super(repaint: time);
  final Animation<double> time;
  final Color shackle;
  final Color body;
  final Color keyhole;

  static final _open = TweenSequence([
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 15),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 20,
    ),
    TweenSequenceItem(tween: ConstantTween(0.0), weight: 45),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 20,
    ),
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    final open = _open.transform(time.value);
    canvas
      ..translate(size.width / 2, size.height)
      ..rotate(-0.08 * open);
    final lift = 10 * open;
    final loop = Path()
      ..moveTo(-22, -40 - lift)
      ..lineTo(-22, -46 - lift)
      ..arcToPoint(Offset(22, -46 - lift), radius: const Radius.circular(22))
      ..lineTo(22, -34 - lift);
    canvas
      ..drawPath(
        // 왼쪽 다리는 열려도 몸통에 꽂혀 있다.
        loop..addPath(
          Path()
            ..moveTo(-22, -46 - lift)
            ..lineTo(-22, -34),
          Offset.zero,
        ),
        Paint()
          ..color = shackle
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8,
      )
      ..drawRRect(
        RRect.fromLTRBR(-36, -40, 36, 0, const Radius.circular(4)),
        Paint()..color = body,
      )
      ..drawRRect(
        RRect.fromLTRBR(-3.5, -27, 3.5, -13, const Radius.circular(2)),
        Paint()..color = keyhole,
      );
  }

  @override
  bool shouldRepaint(_LockPainter old) =>
      shackle != old.shackle || body != old.body || keyhole != old.keyhole;
}
