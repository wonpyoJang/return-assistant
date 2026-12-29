import 'dart:async';
import 'dart:developer' as developer;

import 'package:camera/camera.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/parking_judge.dart';
import 'camera_frame.dart';
import '../labels.dart';
import 'camera_step.dart';

/// 카메라가 안 되어도 반납은 끝낼 수 있어야 한다.
class PhoneCamera extends StatefulWidget {
  const PhoneCamera({required this.step, this.log = _developerLog, super.key});

  final CameraStep step;
  final void Function(String line) log;

  /// 개발 도구에만 보이고 배포한 앱에서는 아무 일도 하지 않는다.
  static void _developerLog(String line) => developer.log(line, name: 'camera');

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
    } on Object catch (error) {
      widget.log('켜지 못함: $error');
      await controller?.dispose();
      return null;
    }
  }

  Future<void> _shoot() async {
    setState(() => _shooting = true);
    String? path;
    try {
      path = (await _controller!.takePicture()).path;
    } on CameraException catch (error) {
      widget.log('찍지 못함: $error');
      path = null;
    }
    if (mounted) _finish(path);
  }

  void _finish(String? path) {
    final step = widget.step;
    // 카메라를 못 켜면 안내를 읽던 중에도 바로 반납할 수 있다.
    if (step.secondsLeft == null) step.onCloseGuide();
    step.onPhoto(ParkingPhoto(ParkingPhoto.newId(clock.now()), path: path));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return _NoCamera(
        onReturn: () => _finish(null),
        onCancel: widget.step.onCancel,
      );
    }
    final controller = _controller;
    return CameraFrame(
      viewfinder: ColoredBox(
        color: CameraColors.backdrop,
        child: controller == null
            ? const Center(child: CircularProgressIndicator())
            : _FilledPreview(controller),
      ),
      secondsLeft: widget.step.secondsLeft,
      covered: widget.step.covered,
      onShoot: controller == null || _shooting ? null : _shoot,
      onCloseGuide: widget.step.onCloseGuide,
      onCancel: widget.step.onCancel,
    );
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

/// 틀을 빈틈없이 채우고 넘친 가장자리만 가린다. 비율은 바꾸지 않는다.
class _FilledPreview extends StatelessWidget {
  const _FilledPreview(this.controller);
  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    final aspect = 1 / controller.value.aspectRatio;
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: 1000 * aspect,
        height: 1000,
        child: CameraPreview(controller),
      ),
    );
  }
}
