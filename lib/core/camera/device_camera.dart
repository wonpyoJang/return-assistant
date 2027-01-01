import 'dart:async';
import 'dart:developer' as developer;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

sealed class CameraStatus {
  const CameraStatus();

  /// 카메라 없이 쓸 화면을 보여야 하면 그 까닭. 다시 켜 보는 동안에도 남는다.
  CameraFailed? get failure => null;
}

class CameraOpening extends CameraStatus {
  const CameraOpening({this.failure});

  @override
  final CameraFailed? failure;
}

class CameraReady extends CameraStatus {
  const CameraReady._(this._controller, this.shoot);
  final CameraController _controller;

  /// 찍은 사진의 경로를 넘긴다. 찍지 못했으면 null이다. 이미 찍는 중이거나
  /// 그사이 화면이 없어졌으면 부르지 않는다.
  final Future<void> Function(void Function(String? path) onShot) shoot;

  Widget get preview => _FilledPreview(_controller);
}

class CameraShooting extends CameraStatus {
  const CameraShooting._(this._controller);
  final CameraController _controller;

  Widget get preview => _FilledPreview(_controller);
}

/// 앱을 내려서 놓아 둔 카메라.
class CameraReleased extends CameraStatus {
  const CameraReleased();
}

class CameraFailed extends CameraStatus {
  const CameraFailed({this.openSettings});

  /// 이용자가 카메라를 막아 두었을 때만 있다. 고장이면 설정에서 할 일이 없다.
  final VoidCallback? openSettings;

  @override
  CameraFailed get failure => this;
}

/// 뒤쪽 카메라를 켜고 놓는 일을 맡는다. 무엇을 그릴지는 [builder]가 정한다.
class DeviceCamera extends StatefulWidget {
  const DeviceCamera({
    required this.builder,
    this.log = developerLog,
    super.key,
  });

  final Widget Function(BuildContext context, CameraStatus status) builder;
  final void Function(String line) log;

  /// 개발 도구에만 보이고 배포한 앱에서는 아무 일도 하지 않는다.
  static void developerLog(String line) => developer.log(line, name: 'camera');

  @override
  State<DeviceCamera> createState() => _DeviceCameraState();
}

class _DeviceCameraState extends State<DeviceCamera>
    with WidgetsBindingObserver {
  CameraStatus _status = const CameraOpening();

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
    switch ((state, _status)) {
      case (AppLifecycleState.inactive, CameraReady(:final _controller)):
        setState(() => _status = const CameraReleased());
        unawaited(_controller.dispose());
      case (AppLifecycleState.resumed, CameraReleased()):
        setState(() => _status = const CameraOpening());
        unawaited(_open());
      case (AppLifecycleState.resumed, final CameraFailed failure):
        setState(() => _status = CameraOpening(failure: failure));
        unawaited(_open());
      default:
    }
  }

  Future<void> _open() async {
    final opened = await _start();
    if (mounted) {
      setState(() => _status = opened);
    } else if (opened case CameraReady(:final _controller)) {
      await _controller.dispose();
    }
  }

  Future<CameraStatus> _start() async {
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
      return CameraReady._(controller, _shoot);
    } on Object catch (error) {
      widget.log('켜지 못함: $error');
      await controller?.dispose();
      final denied = error is CameraException && _denials.contains(error.code);
      return CameraFailed(openSettings: denied ? _openSettings : null);
    }
  }

  /// 카메라 플러그인이 정한 이름. 부모가 막은 것은 설정에서 풀 수 없어 뺀다.
  static const _denials = {
    'CameraAccessDenied',
    'CameraAccessDeniedWithoutPrompt',
  };

  /// 짝이 되는 코드는 AppDelegate.swift(아이폰)와 MainActivity.kt에 있다.
  static const _settings = MethodChannel('return_assistant/settings');

  Future<void> _openSettings() async {
    try {
      await _settings.invokeMethod<void>('open');
    } on PlatformException catch (error) {
      widget.log('설정을 열지 못함: $error');
    } on MissingPluginException catch (error) {
      widget.log('설정을 열지 못함: $error');
    }
  }

  Future<void> _shoot(void Function(String? path) onShot) async {
    final status = _status;
    if (status is! CameraReady) return;
    setState(() => _status = CameraShooting._(status._controller));
    String? path;
    try {
      path = (await status._controller.takePicture()).path;
    } on CameraException catch (error) {
      widget.log('찍지 못함: $error');
    }
    if (mounted) onShot(path);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_status
        case CameraReady(:final _controller) ||
            CameraShooting(:final _controller)) {
      unawaited(_controller.dispose());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _status);
}

/// 비율은 바꾸지 않는다. 조금 잘리는 틀은 빈틈없이 채우고, 많이 잘리는
/// 틀에서는 찍힐 모습을 다 보인다.
class _FilledPreview extends StatelessWidget {
  const _FilledPreview(this.controller);
  final CameraController controller;

  /// 보통 휴대폰은 15~22%, 짧은 휴대폰과 넓은 화면은 32%부터 가려진다.
  static const _mostHidden = 0.3;

  /// 아이폰의 카메라는 화면이 아니라 손에 든 방향을 따른다. 앱은 세로로
  /// 고정돼 있어, 기울인 만큼 그림을 돌려야 눈앞의 모습과 맞는다.
  static int _turns(BuildContext context, DeviceOrientation held) {
    final screen = View.of(context).display;
    final upright =
        defaultTargetPlatform == TargetPlatform.iOS &&
        screen.size.shortestSide / screen.devicePixelRatio < 600;
    if (!upright) return 0;
    return switch (held) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 1,
      DeviceOrientation.portraitDown => 2,
      DeviceOrientation.landscapeRight => 3,
    };
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, camera, preview) {
        final held = camera.deviceOrientation;
        final turns = _turns(context, held);
        final wide = switch (held) {
          DeviceOrientation.landscapeLeft ||
          DeviceOrientation.landscapeRight => turns == 0,
          _ => false,
        };
        final picture = wide ? camera.aspectRatio : 1 / camera.aspectRatio;
        final frame = box.maxWidth / box.maxHeight;
        final seen = picture < frame ? picture / frame : frame / picture;
        return FittedBox(
          fit: seen < 1 - _mostHidden ? BoxFit.contain : BoxFit.cover,
          child: RotatedBox(quarterTurns: turns, child: preview),
        );
      },
      // 가로와 세로를 다 못박으면 가로로 들었을 때 미리보기가 눌린다.
      child: SizedBox(height: 1000, child: CameraPreview(controller)),
    ),
  );
}
