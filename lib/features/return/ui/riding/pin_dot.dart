import 'package:flutter/material.dart';
import 'package:return_assistant/design/tokens/colors.dart';

class PinDot extends StatelessWidget {
  const PinDot({required this.size, required this.halo, super.key});
  final double size;
  final double halo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: DesignColors.pin,
        border: Border.all(
          color: halo > 4 ? Colors.white : Colors.transparent,
          width: halo > 4 ? 2.5 : 0,
        ),
        boxShadow: [
          BoxShadow(
            color: DesignColors.pin.withValues(alpha: 0.25),
            spreadRadius: halo,
          ),
        ],
      ),
    );
  }
}
