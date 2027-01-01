import 'package:flutter/material.dart';
import 'package:return_assistant/core/camera/device_camera.dart';
import 'package:return_assistant/core/camera/shutter_keys.dart';
import 'package:return_assistant/core/camera/viewfinder.dart';

import 'no_camera.dart';
import 'shooting_frame.dart';
import 'shooting_step.dart';

/// 휴대폰의 카메라로 고장 난 곳을 찍는다.
class FaultCamera extends StatefulWidget {
  const FaultCamera({required this.step, super.key});
  final ShootingStep step;

  @override
  State<FaultCamera> createState() => _FaultCameraState();
}

class _FaultCameraState extends State<FaultCamera> {
  bool _failed = false;

  void _onShot(String? path) {
    if (path == null) {
      setState(() => _failed = true);
    } else {
      widget.step.onPhoto(path);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return NoCamera(onClose: widget.step.onClose);
    return DeviceCamera(
      builder: (context, camera) {
        if (camera.failure case final failure?) {
          return NoCamera(
            onSettings: failure.openSettings,
            onClose: widget.step.onClose,
          );
        }
        final onShoot = switch (camera) {
          CameraReady(:final shoot) => () => shoot(_onShot),
          _ => null,
        };
        return ShutterKeys(
          onPressed: onShoot,
          child: ShootingFrame(
            viewfinder: Viewfinder(camera),
            onShoot: onShoot,
            onClose: widget.step.onClose,
          ),
        );
      },
    );
  }
}
