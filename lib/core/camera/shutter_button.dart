import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

class ShutterButton extends StatelessWidget {
  const ShutterButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: CameraColors.onBackdrop, width: 3),
      ),
      child: IconButton(
        tooltip: label,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(60),
          backgroundColor: CameraColors.onBackdrop,
          disabledBackgroundColor: CameraColors.shutterOff,
        ),
        onPressed: onPressed,
        icon: const SizedBox.shrink(),
      ),
    );
  }
}
