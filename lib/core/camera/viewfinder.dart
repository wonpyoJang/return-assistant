import 'package:flutter/material.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import 'device_camera.dart';

/// 카메라에 비친 모습. 아직 켜지지 않았으면 기다리는 표시를 보인다.
class Viewfinder extends StatelessWidget {
  const Viewfinder(this.camera, {super.key});
  final CameraStatus camera;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: DesignColors.camera,
    child: switch (camera) {
      CameraReady(:final preview) || CameraShooting(:final preview) => preview,
      CameraOpening() || CameraReleased() || CameraFailed() => const Center(
        child: CircularProgressIndicator(color: DesignColors.onCamera),
      ),
    },
  );
}
