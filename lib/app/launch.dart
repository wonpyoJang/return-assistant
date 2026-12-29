import 'package:flutter/widgets.dart';

/// 지금 온 링크가 앱을 켠 링크인지 가린다.
///
/// 아이폰은 꺼진 앱을 링크로 켜도 첫 화면을 그린 뒤에야 링크를 넘긴다. 이미
/// 켜져 있던 앱에 링크가 오려면 앱이 한 번은 뒤로 갔어야 한다.
class Launch {
  Launch() {
    _listener = AppLifecycleListener(
      onHide: () {
        _isOpening = false;
        _listener.dispose();
      },
    );
  }

  late final AppLifecycleListener _listener;
  bool _isOpening = true;

  bool get isOpening => _isOpening;
}
