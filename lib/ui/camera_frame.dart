import 'package:flutter/material.dart';

import '../l10n/labels.dart';
import 'theme.dart';

class CameraFrame extends StatelessWidget {
  const CameraFrame({
    required this.viewfinder,
    required this.secondsLeft,
    required this.onShoot,
    required this.onCancel,
    super.key,
  });

  final Widget viewfinder;
  final int secondsLeft;
  final VoidCallback? onShoot;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    // 카메라 화면을 글자가 다 덮지 않게 한다.
    final textScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 2);
    return ColoredBox(
      color: CameraColors.backdrop,
      child: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Text(
                l10n.cameraTitle,
                textAlign: TextAlign.center,
                textScaler: textScaler,
                style: texts.titleMedium?.copyWith(
                  color: CameraColors.onBackdrop,
                ),
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    viewfinder,
                    Align(
                      alignment: Alignment.topCenter,
                      child: _TimeLeft(secondsLeft, textScaler),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: _Shutter(onPressed: onShoot),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight / 4),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 4),
                child: Text(
                  l10n.cameraTip,
                  textAlign: TextAlign.center,
                  textScaler: textScaler,
                  style: texts.bodyMedium?.copyWith(
                    color: CameraColors.onBackdrop,
                  ),
                ),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: CameraColors.onBackdrop,
              ),
              onPressed: onCancel,
              child: Text(l10n.keepRidingButton, textScaler: textScaler),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _TimeLeft extends StatelessWidget {
  const _TimeLeft(this.seconds, this.textScaler);
  final int seconds;
  final TextScaler textScaler;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: CameraColors.chip,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        AppLocalizations.of(context).cameraSecondsLeft(seconds),
        textAlign: TextAlign.center,
        textScaler: textScaler,
        style: const TextStyle(
          color: CameraColors.onChip,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: CameraColors.onBackdrop, width: 3),
      ),
      child: IconButton(
        tooltip: AppLocalizations.of(context).cameraShoot,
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
