import 'package:flutter/material.dart';

class CameraFrame extends StatelessWidget {
  const CameraFrame({
    required this.viewfinder,
    required this.secondsLeft,
    required this.onShoot,
    super.key,
  });

  final Widget viewfinder;
  final int secondsLeft;
  final VoidCallback? onShoot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        viewfinder,
        Align(
          alignment: Alignment.topCenter,
          child: Container(
            margin: const EdgeInsets.only(top: 40),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xE61B211F),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              '$secondsLeft초 남음 · 요금 멈춤',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 36),
            child: IconButton.filled(
              tooltip: '사진 찍기',
              iconSize: 36,
              padding: const EdgeInsets.all(18),
              onPressed: onShoot,
              icon: const Icon(Icons.photo_camera),
            ),
          ),
        ),
      ],
    );
  }
}
