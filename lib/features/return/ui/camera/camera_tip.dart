import 'package:flutter/material.dart';

/// 카메라 화면을 글자가 다 덮지 않게 한다.
TextScaler cameraScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2);

class CameraTip extends StatelessWidget {
  const CameraTip({required this.color, required this.textColor, super.key});
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
      child: Text(
        'TIP!',
        textScaler: TextScaler.noScaling,
        style: TextStyle(color: textColor, fontSize: 12),
      ),
    );
  }
}
