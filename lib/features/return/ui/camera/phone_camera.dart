import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:return_assistant/core/camera/device_camera.dart';
import 'package:return_assistant/core/camera/shutter_keys.dart';
import 'package:return_assistant/core/camera/viewfinder.dart';
import 'package:return_assistant/design/design.dart';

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
      if (camera.failure case final failure?) {
        return _NoCamera(
          onSettings: failure.openSettings,
          onReturn: () => _finish(null),
          onCancel: step.onCancel,
        );
      }
      final onShoot = switch (camera) {
        CameraReady(:final shoot) => () => shoot(_finish),
        _ => null,
      };
      return ShutterKeys(
        // 안내를 읽거나 팝업이 떠 있으면 아직 찍을 때가 아니다.
        onPressed: step.secondsLeft == null ? null : onShoot,
        child: CameraFrame(
          viewfinder: Viewfinder(camera),
          secondsLeft: step.secondsLeft,
          covered: step.covered,
          onShoot: onShoot,
          onCloseGuide: step.onCloseGuide,
          onCancel: step.onCancel,
        ),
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
  const _NoCamera({
    required this.onSettings,
    required this.onReturn,
    required this.onCancel,
  });
  final VoidCallback? onSettings;
  final VoidCallback onReturn;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return NoCameraLayout(
      title: l10n.cameraFailedTitle,
      body: onSettings == null ? l10n.cameraFailedBody : l10n.cameraDeniedBody,
      button: l10n.returnWithoutPhoto,
      onPressed: onReturn,
      settings: l10n.openSettings,
      onSettings: onSettings,
      secondary: l10n.keepRidingButton,
      onSecondary: onCancel,
    );
  }
}
