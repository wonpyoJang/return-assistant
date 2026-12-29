import 'package:flutter/services.dart';

import '../../domain/interface/port/connection_signal.dart';

/// 휴대폰이 보내는 「지금 통신이 되는지」에서 돌아온 순간만 고른다.
/// 짝이 되는 코드는 Connection.swift(아이폰)와 Connection.kt에 있다.
class PhoneConnection implements ConnectionSignal {
  const PhoneConnection();

  static const _channel = EventChannel('return_assistant/connection');

  /// 듣는 동안만 휴대폰이 통신을 살핀다. 통로가 하나라 한 곳에서만 듣는다.
  @override
  Stream<void> get restored {
    bool? wasOnline;
    return _channel
        .receiveBroadcastStream()
        // 신호가 고장 나도 정해진 시간마다 다시 보낸다.
        .handleError((Object _) {})
        .where((now) {
          final isBack = wasOnline == false && now == true;
          wasOnline = now == true;
          return isBack;
        });
  }
}
