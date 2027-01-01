import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// 펼친 휴대폰이나 태블릿에서 이름과 값이 멀어지지 않게, 내용을 정한 폭까지만
/// 늘리고 가운데에 둔다. 그보다 좁은 화면은 그대로다.
class ReadingWidth extends StatelessWidget {
  const ReadingWidth({required this.child, this.max = column, super.key});

  /// 양옆 여백 20을 빼면 내용은 480이다.
  static const column = 520.0;

  /// 양옆 여백 20을 빼면 목록은 560이다.
  static const list = 600.0;

  final Widget child;
  final double max;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: _Capped(
      max: max,
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

/// ConstrainedBox는 높이를 어림할 때 줄이기 전의 폭을 쓴다. 그러면 글이 몇
/// 줄인지 적게 세어 IntrinsicHeight 안에서 아래가 잘린다.
class _Capped extends SingleChildRenderObjectWidget {
  const _Capped({required this.max, super.child});
  final double max;

  @override
  _RenderCapped createRenderObject(BuildContext context) => _RenderCapped(max);

  @override
  void updateRenderObject(BuildContext context, _RenderCapped renderObject) =>
      renderObject.additionalConstraints = BoxConstraints(maxWidth: max);
}

class _RenderCapped extends RenderConstrainedBox {
  _RenderCapped(double max)
    : super(additionalConstraints: BoxConstraints(maxWidth: max));

  double _cap(double width) => math.min(width, additionalConstraints.maxWidth);

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(_cap(width));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(_cap(width));
}
