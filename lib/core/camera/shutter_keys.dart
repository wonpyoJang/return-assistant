import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// 휴대폰 옆의 버튼으로도 사진을 찍게 한다. 볼륨 버튼과 아이폰의 카메라
/// 컨트롤이 해당한다.
/// 짝이 되는 코드는 ShutterKeys.swift(아이폰)와 ShutterKeys.kt에 있다.
class ShutterKeys extends StatefulWidget {
  const ShutterKeys({required this.onPressed, required this.child, super.key});

  /// 지금 찍을 수 없으면 null이다. 그동안 버튼은 원래대로 소리를 조절한다.
  final VoidCallback? onPressed;
  final Widget child;

  @override
  State<ShutterKeys> createState() => _ShutterKeysState();
}

class _ShutterKeysState extends State<ShutterKeys> {
  static const _channel = EventChannel('return_assistant/shutter_keys');

  /// 통로가 하나라, 한 화면이 놓기 전에 다음 화면이 들어도 끊기지 않게 나눈다.
  static final Stream<Object?> _presses = _channel
      .receiveBroadcastStream()
      .handleError((Object _) {});

  StreamSubscription<Object?>? _listening;

  void _listenWhileAble() {
    final able =
        widget.onPressed != null &&
        // 위에 창이 떠 있으면 카메라를 보고 있는 것이 아니다.
        (ModalRoute.isCurrentOf(context) ?? true) &&
        // 화면 읽기를 쓰는 사람은 볼륨 버튼으로 읽는 소리를 키운다.
        !MediaQuery.accessibleNavigationOf(context);
    if (!able) {
      unawaited(_listening?.cancel());
      _listening = null;
    } else {
      _listening ??= _presses.listen((_) => widget.onPressed?.call());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _listenWhileAble();
  }

  @override
  void didUpdateWidget(ShutterKeys oldWidget) {
    super.didUpdateWidget(oldWidget);
    _listenWhileAble();
  }

  @override
  void dispose() {
    unawaited(_listening?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
