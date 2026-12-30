import 'package:flutter/services.dart';

import 'connection.dart';

/// 휴대폰에게 듣는 통신 상태.
/// 짝이 되는 코드는 Connection.swift(아이폰)와 Connection.kt에 있다.
class PhoneConnection implements Connection {
  const PhoneConnection();

  static const _channel = EventChannel('return_assistant/connection');

  /// 통로가 하나라 [isOnlineProvider] 한 곳에서만 듣는다. 고장 나면 조용히
  /// 넘어가고, 하던 요청은 정해진 때에 다시 보낸다.
  @override
  Stream<bool> get online => _channel
      .receiveBroadcastStream()
      .handleError((Object _) {})
      .map((now) => now == true);
}
