import 'package:flutter/material.dart';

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
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: max),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}
