import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/interface/port/ride_display.dart';
import '../../domain/value_object/ride_status.dart';

/// [brief]는 아주 좁은 자리에 쓴다. 없으면 이용 시간이나 그림만 보인다.
typedef RideWords = ({String title, String body, String? brief});

/// 아이폰의 실시간 현황과 안드로이드의 진행 중 알림. 짝이 되는 코드는
/// RideActivity.swift와 RideNotice.kt에 있다.
class PhoneRideDisplay implements RideDisplay {
  PhoneRideDisplay(this.words);

  /// 타는 사이 언어가 바뀔 수 있어 보일 때 묻는다.
  final RideWords Function(RideStatus status) words;

  static const _channel = MethodChannel('return_assistant/ride_display');

  /// 알림 허락은 앱에 하나라 늦은 답 알림(LateNotice.kt)이 함께 묻는다.
  static const _notice = MethodChannel('return_assistant/late_notice');

  /// 아이폰은 허락을 따로 묻지 않고, 이용자가 잠금 화면에서 바로 끌 수 있다.
  @override
  Future<void> prepare() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    await _call(_notice, 'askPermission');
  }

  @override
  void show(RideStatus status) {
    final (:title, :body, :brief) = words(status);
    unawaited(
      _call(_channel, 'show', {
        'state': switch (status) {
          OnRide() => 'riding',
          ReturnPending() => 'pending',
          RideEnded() => 'ended',
        },
        'title': title,
        'body': body,
        'brief': ?brief,
        if (status case OnRide(:final startedAt))
          'startedAtMs': startedAt.millisecondsSinceEpoch,
      }),
    );
  }

  Future<void> _call(
    MethodChannel channel,
    String method, [
    Map<String, Object>? values,
  ]) async {
    try {
      await channel.invokeMethod<Object?>(method, values);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
