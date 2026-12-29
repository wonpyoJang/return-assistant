import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';

/// 사진을 찍는 버튼. 카메라가 준비되기 전에는 회색이고 눌리지 않는다.
class Shutter extends StatelessWidget {
  const Shutter({required this.label, required this.onPressed, super.key});
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Container(
    width: Extent.shutter,
    height: Extent.shutter,
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: DesignColors.onCamera, width: 3),
    ),
    child: IconButton(
      tooltip: label,
      style: IconButton.styleFrom(
        backgroundColor: DesignColors.onCamera,
        disabledBackgroundColor: DesignColors.cameraOff,
      ),
      onPressed: onPressed,
      icon: const SizedBox.shrink(),
    ),
  );
}
