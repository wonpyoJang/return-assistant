import 'package:flutter/material.dart';

import '../features/return/infrastructure/fake/fake_world.dart';

/// 카메라에 비친 거리를 흉내 낸 그림.
class StreetScene extends StatelessWidget {
  const StreetScene(this.scene, {super.key});
  final Scene scene;

  @override
  Widget build(BuildContext context) {
    final onBlock = scene == Scene.tactile;
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _StreetPainter()),
        Align(
          alignment: Alignment(onBlock ? 0.05 : -0.75, 0.35),
          child: const Icon(
            Icons.pedal_bike,
            size: 150,
            color: Color(0xFF1B211F),
          ),
        ),
        if (scene == Scene.dark) const ColoredBox(color: Color(0xD9000000)),
      ],
    );
  }
}

class _StreetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFFC9CEC9);
    canvas.drawRect(Offset.zero & size, paint);

    paint
      ..color = const Color(0xFFB4BAB4)
      ..strokeWidth = 2;
    for (var y = 0.0; y < size.height; y += 44) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final left = size.width * 0.56;
    paint.color = const Color(0xFFF2B705);
    canvas.drawRect(Rect.fromLTWH(left, 0, 64, size.height), paint);
    paint.color = const Color(0xFFCC9900);
    for (var y = 12.0; y < size.height; y += 20) {
      for (var x = left + 12; x < left + 60; x += 20) {
        canvas.drawCircle(Offset(x, y), 5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StreetPainter oldDelegate) => false;
}
