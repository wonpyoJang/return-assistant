import 'package:flutter/material.dart';
import 'package:return_assistant/core/camera/shutter_button.dart';
import 'package:return_assistant/core/theme.dart';

import '../labels.dart';
import '../../../../design/tokens/shape.dart';

/// 반납과 달리 서두를 일이 없어 시간을 재지 않는다.
class ShootingFrame extends StatelessWidget {
  const ShootingFrame({
    required this.viewfinder,
    required this.onShoot,
    required this.onClose,
    super.key,
  });

  final Widget viewfinder;
  final VoidCallback? onShoot;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
    return Column(
      children: [
        Row(
          children: [
            BackButton(color: CameraColors.onBackdrop, onPressed: onClose),
            Expanded(
              child: Text(
                l10n.faultCameraTitle,
                textAlign: TextAlign.center,
                textScaler: scaler,
                style: texts.titleMedium?.copyWith(
                  color: CameraColors.onBackdrop,
                ),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(Corner.lg),
            child: Stack(
              fit: StackFit.expand,
              children: [
                viewfinder,
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: ShutterButton(
                      label: l10n.cameraShoot,
                      onPressed: onShoot,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Text(
            l10n.faultCameraTip,
            textAlign: TextAlign.center,
            textScaler: scaler,
            style: texts.bodyLarge?.copyWith(color: CameraColors.onBackdrop),
          ),
        ),
      ],
    );
  }
}
