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

/// 둘레를 도는 선 안에 올려 보내는 화살표가 있다. 잠긴 것으로 보이지 않게
/// 자물쇠는 그리지 않는다.
class SendingPicture extends StatelessWidget {
  const SendingPicture({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return _Loop(
      period: const Duration(milliseconds: 1200),
      still: 0,
      painter: (time) => _RingPainter(
        time,
        ring: colors.surfaceContainerHigh,
        line: colors.onSurface,
      ),
      child: Icon(Icons.arrow_upward, size: 36, color: colors.onSurface),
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

class _RingPainter extends CustomPainter {
  _RingPainter(this.time, {required this.ring, required this.line})
    : super(repaint: time);
  final Animation<double> time;
  final Color ring;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final place = (Offset.zero & size).deflate(2);
    canvas
      ..drawOval(place, brush)
      ..drawArc(
        place,
        (time.value - 0.375) * 2 * pi,
        pi / 2,
        false,
        brush..color = line,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => ring != old.ring || line != old.line;
}
