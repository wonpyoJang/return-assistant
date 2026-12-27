import 'dart:async';

import 'package:camera/camera.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../domain/parking_judge.dart';
import 'camera_frame.dart';

/// 카메라가 안 되어도 반납은 끝낼 수 있어야 한다.
class PhoneCamera extends StatefulWidget {
  const PhoneCamera({
    required this.secondsLeft,
    required this.onPhoto,
    super.key,
  });

  final int secondsLeft;
  final ValueChanged<ParkingPhoto> onPhoto;

  @override
  State<PhoneCamera> createState() => _PhoneCameraState();
}

class _PhoneCameraState extends State<PhoneCamera> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _opening = false;
  bool _failed = false;
  bool _shooting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_open());
  }

  /// 앱을 내리면 iOS가 카메라를 멈추므로 놓았다가 다시 켠다.
  /// 권한 창이 떠도 앱이 잠깐 비활성이 되는데, 그때는 아직 켜는 중이다.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive && !_shooting) {
      final controller = _controller;
      if (controller == null) return;
      setState(() => _controller = null);
      unawaited(controller.dispose());
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      unawaited(_open());
    }
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    final controller = await _start();
    _opening = false;
    if (!mounted) {
      await controller?.dispose();
      return;
    }
    setState(() {
      _controller = controller;
      _failed = controller == null;
    });
  }

  Future<CameraController?> _start() async {
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      return controller;
    } on Object {
      await controller?.dispose();
      return null;
    }
  }

  Future<void> _shoot() async {
    setState(() => _shooting = true);
    String? path;
    try {
      path = (await _controller!.takePicture()).path;
    } on CameraException {
      path = null;
    }
    if (mounted) _finish(path);
  }

  void _finish(String? path) => widget.onPhoto(
    ParkingPhoto('photo-${clock.now().millisecondsSinceEpoch}', path: path),
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return _NoCamera(onReturn: () => _finish(null));
    final controller = _controller;
    return CameraFrame(
      viewfinder: ColoredBox(
        color: const Color(0xFF1B211F),
        child: controller == null
            ? const Center(child: CircularProgressIndicator())
            : Center(child: CameraPreview(controller)),
      ),
      secondsLeft: widget.secondsLeft,
      onShoot: controller == null || _shooting ? null : _shoot,
    );
  }
}

class _NoCamera extends StatelessWidget {
  const _NoCamera({required this.onReturn});
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '카메라를 켜지 못했어요',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Text(
            '설정에서 카메라를 허용할 수 있어요.\n'
            '지금은 사진 없이 반납해도 됩니다.',
            style: TextStyle(fontSize: 16, height: 1.5),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: onReturn, child: const Text('사진 없이 반납하기')),
        ],
      ),
    );
  }
}
