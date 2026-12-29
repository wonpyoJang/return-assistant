import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:return_assistant/core/camera/device_camera.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/entity/parking_photo.dart';
import '../labels.dart';
import 'camera_frame.dart';
import 'camera_step.dart';

/// 카메라가 안 되어도 반납은 끝낼 수 있어야 한다.
class PhoneCamera extends StatelessWidget {
  const PhoneCamera({
    required this.step,
    this.log = DeviceCamera.developerLog,
    super.key,
  });

  final CameraStep step;
  final void Function(String line) log;

  @override
  Widget build(BuildContext context) => DeviceCamera(
    log: log,
    builder: (context, camera) {
      if (camera case CameraFailed() || CameraOpening(afterFailure: true)) {
        return _NoCamera(
          onReturn: () => _finish(null),
          onCancel: step.onCancel,
        );
      }
      return CameraFrame(
        viewfinder: ColoredBox(
          color: CameraColors.backdrop,
          child: switch (camera) {
            CameraReady(:final preview) ||
            CameraShooting(:final preview) => preview,
            CameraOpening() ||
            CameraReleased() ||
            CameraFailed() => const Center(child: CircularProgressIndicator()),
          },
        ),
        secondsLeft: step.secondsLeft,
        covered: step.covered,
        onShoot: switch (camera) {
          CameraReady(:final shoot) => () async {
            final path = await shoot();
            if (context.mounted) _finish(path);
          },
          _ => null,
        },
        onCloseGuide: step.onCloseGuide,
        onCancel: step.onCancel,
      );
    },
  );

  void _finish(String? path) {
    // 카메라를 못 켜면 안내를 읽던 중에도 바로 반납할 수 있다.
    if (step.secondsLeft == null) step.onCloseGuide();
    step.onPhoto(ParkingPhoto(ParkingPhoto.newId(clock.now()), path: path));
  }
}

class _NoCamera extends StatelessWidget {
  const _NoCamera({required this.onReturn, required this.onCancel});
  final VoidCallback onReturn;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.cameraFailedTitle, style: texts.headlineMedium),
              const SizedBox(height: 12),
              Text(l10n.cameraFailedBody, style: texts.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onReturn,
                child: Text(l10n.returnWithoutPhoto),
              ),
              Center(
                child: TextButton(
                  onPressed: onCancel,
                  child: Text(l10n.keepRidingButton),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
