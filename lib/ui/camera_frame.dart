import 'package:flutter/material.dart';

import '../l10n/labels.dart';
import 'theme.dart';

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
    final l10n = AppLocalizations.of(context);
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
              color: CameraColors.chip,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              l10n.cameraSecondsLeft(secondsLeft),
              style: const TextStyle(
                color: CameraColors.onBackdrop,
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
              tooltip: l10n.cameraShoot,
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
