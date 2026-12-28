import 'package:flutter/material.dart';

/// 진짜 지도가 아니라 길 모양만 그린 그림이다. 실제 위치와 상관없다.
class MapSketch extends StatelessWidget {
  const MapSketch({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _MapPainter(
        ground: colors.surfaceContainerHigh,
        road: colors.surface,
      ),
      child: Center(
        child: Icon(Icons.navigation, size: 32, color: colors.tertiary),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  const _MapPainter({required this.ground, required this.road});
  final Color ground;
  final Color road;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = ground);
    final paint = Paint()..color = road;
    void street(double x1, double y1, double x2, double y2, double width) {
      canvas.drawLine(
        Offset(x1 * size.width, y1 * size.height),
        Offset(x2 * size.width, y2 * size.height),
        paint..strokeWidth = width,
      );
    }

    street(-0.1, 0.62, 1.1, 0.38, 22);
    street(0.42, -0.1, 0.6, 1.1, 18);
    street(-0.1, 0.25, 0.5, 0.12, 9);
    street(0.12, -0.1, 0.24, 1.1, 9);
    street(0.86, -0.1, 0.9, 1.1, 9);
    street(0.5, 0.82, 1.1, 0.7, 9);
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.ground != ground || old.road != road;
}
