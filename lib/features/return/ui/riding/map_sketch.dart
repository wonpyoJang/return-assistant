import 'dart:math';

import 'package:flutter/material.dart';

/// 진짜 지도가 아니라 동네 지도처럼 그린 그림이다. 실제 위치와 상관없다.
class MapSketch extends StatelessWidget {
  const MapSketch({super.key});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _MapPainter(switch (Theme.of(context).brightness) {
        Brightness.light => _day,
        Brightness.dark => _night,
      }),
      size: Size.infinite,
      child: Stack(
        children: [
          for (final (x, y, icon, color) in _places)
            Align(
              alignment: Alignment(x, y),
              child: CircleAvatar(
                radius: 9,
                backgroundColor: color,
                child: Icon(icon, size: 12, color: Colors.white),
              ),
            ),
        ],
      ),
    ),
  );
}

const _shop = Color(0xFFD9A21B);
const _home = Color(0xFF8C8478);
const _office = Color(0xFF6F9BE8);
const _food = Color(0xFFD9785F);
const _places = [
  (-0.88, -0.42, Icons.shopping_basket, _shop),
  (-0.5, -0.3, Icons.apartment, _home),
  (0.1, -0.36, Icons.apartment, _home),
  (0.72, -0.44, Icons.local_gas_station, _office),
  (-0.72, -0.08, Icons.restaurant, _food),
  (0.62, -0.12, Icons.account_balance, _office),
  (-0.32, 0.06, Icons.apartment, _home),
  (0.9, 0.02, Icons.shopping_basket, _shop),
];

typedef _Palette = ({
  Color ground,
  Color block,
  Color house,
  Color zone,
  Color outline,
  Color avenue,
  Color avenueEdge,
  Color park,
  Color walk,
});

const _Palette _day = (
  ground: Color(0xFFFDFDFC),
  block: Color(0xFFF1F0EC),
  house: Color(0xFFF6E3D3),
  zone: Color(0xFFC3C4C7),
  outline: Color(0xFF3A3B3E),
  avenue: Color(0xFFFAE8A0),
  avenueEdge: Color(0xFFE9CF74),
  park: Color(0xFFCDE8C2),
  walk: Color(0xFFB8435F),
);

const _Palette _night = (
  ground: Color(0xFF2B2D31),
  block: Color(0xFF212327),
  house: Color(0xFF33302E),
  zone: Color(0xFF46484D),
  outline: Color(0xFF7A7C82),
  avenue: Color(0xFF6B5D2C),
  avenueEdge: Color(0xFF85733A),
  park: Color(0xFF2C4530),
  walk: Color(0xFF9A4A5E),
);

/// 동네를 기울인 정도.
const _tilt = 0.72;

class _MapPainter extends CustomPainter {
  const _MapPainter(this.colors);
  final _Palette colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawColor(colors.ground, BlendMode.src)
      ..translate(size.width / 2, size.height / 2)
      ..rotate(_tilt);
    final reach = (size.longestSide / 100).ceil();
    for (var column = -reach; column <= reach; column++) {
      for (var row = -reach; row <= reach; row++) {
        final middle = Offset(column * 100 + 52, row * 72 + 37);
        if (_shows(middle, 52, size)) _block(canvas, column, row);
      }
    }

    final far = size.longestSide;
    final fill = Paint();
    canvas
      ..drawRect(
        Rect.fromLTRB(-far, -122, far, -84),
        fill..color = colors.avenueEdge,
      )
      ..drawRect(
        Rect.fromLTRB(-far, -119, far, -87),
        fill..color = colors.avenue,
      );
    fill.color = colors.walk;
    for (var at = -far; at < far; at += 7) {
      for (final dot in [Offset(at, -64), Offset(-52, at), Offset(148, at)]) {
        if (_shows(dot, 1.3, size)) canvas.drawCircle(dot, 1.3, fill);
      }
    }
  }

  /// 기울인 동네의 [at]에서 [reach]만큼 뻗은 것이 화면에 걸치는지.
  static bool _shows(Offset at, double reach, Size size) {
    final x = at.dx * cos(_tilt) - at.dy * sin(_tilt);
    final y = at.dx * sin(_tilt) + at.dy * cos(_tilt);
    return x.abs() < size.width / 2 + reach &&
        y.abs() < size.height / 2 + reach;
  }

  /// 늘 같은 동네가 나오게 자리 번호로 모양을 고른다.
  void _block(Canvas canvas, int column, int row) {
    final pick = (column * 7 + row * 11) % 9;
    final rect = Rect.fromLTWH(column * 100 + 10, row * 72 + 8, 84, 58);
    final fill = Paint();
    if (pick == 0 || pick == 4) {
      final shape = Path()
        ..moveTo(rect.left, rect.top + 6)
        ..lineTo(rect.right - 14, rect.top)
        ..lineTo(rect.right, rect.bottom - 10)
        ..lineTo(rect.left + 8, rect.bottom)
        ..close();
      canvas
        ..drawPath(shape, fill..color = colors.zone)
        ..drawPath(
          shape,
          Paint()
            ..color = colors.outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      return;
    }
    canvas.drawRect(rect, fill..color = colors.block);
    if (pick == 7) {
      canvas.drawRect(rect.deflate(16), fill..color = colors.park);
      return;
    }
    fill.color = colors.house;
    final random = Random(column * 31 + row);
    for (var x = 0; x < 4; x++) {
      for (var y = 0; y < 3; y++) {
        if (random.nextInt(3) == 0) continue;
        canvas.drawRect(
          Rect.fromLTWH(rect.left + 5 + x * 20, rect.top + 4 + y * 18, 14, 13),
          fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.colors != colors;
}
