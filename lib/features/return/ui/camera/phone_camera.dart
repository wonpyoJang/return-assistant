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

sealed class _Camera {
  const _Camera();
}

class _Opening extends _Camera {
  const _Opening({this.afterFailure = false});

  /// 다시 켜 보는 동안에도 사진 없이 반납할 수 있게 한다.
  final bool afterFailure;
}

class _Ready extends _Camera {
  const _Ready(this.controller);
  final CameraController controller;
}

class _Shooting extends _Camera {
  const _Shooting(this.controller);
  final CameraController controller;
}

/// 앱을 내려서 놓아 둔 카메라.
class _Released extends _Camera {
  const _Released();
}

class _Failed extends _Camera {
  const _Failed();
}

class _PhoneCameraState extends State<PhoneCamera> with WidgetsBindingObserver {
  _Camera _camera = const _Opening();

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
    switch ((state, _camera)) {
      case (AppLifecycleState.inactive, _Ready(:final controller)):
        setState(() => _camera = const _Released());
        unawaited(controller.dispose());
      case (AppLifecycleState.resumed, _Released()):
        setState(() => _camera = const _Opening());
        unawaited(_open());
      case (AppLifecycleState.resumed, _Failed()):
        setState(() => _camera = const _Opening(afterFailure: true));
        unawaited(_open());
      default:
    }
  }

  Future<void> _open() async {
    final controller = await _start();
    if (!mounted) {
      await controller?.dispose();
      return;
    }
    setState(() {
      _camera = controller == null ? const _Failed() : _Ready(controller);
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

  Future<void> _shoot(CameraController controller) async {
    setState(() => _camera = _Shooting(controller));
    String? path;
    try {
      path = (await controller.takePicture()).path;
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
    if (_camera
        case _Ready(:final controller) || _Shooting(:final controller)) {
      unawaited(controller.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    if (camera case _Failed() || _Opening(afterFailure: true)) {
      return _NoCamera(
        onReturn: () => _finish(null),
        onCancel: widget.step.onCancel,
      );
    }
    return CameraFrame(
      viewfinder: ColoredBox(
        color: CameraColors.backdrop,
        child: switch (camera) {
          _Ready(:final controller) ||
          _Shooting(:final controller) => _FilledPreview(controller),
          _Opening() ||
          _Released() ||
          _Failed() => const Center(child: CircularProgressIndicator()),
        },
      ),
      secondsLeft: widget.step.secondsLeft,
      covered: widget.step.covered,
      onShoot: switch (camera) {
        _Ready(:final controller) => () => _shoot(controller),
        _ => null,
      },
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
