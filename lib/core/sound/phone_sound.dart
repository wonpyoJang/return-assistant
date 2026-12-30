import 'dart:async';

import 'package:flutter/services.dart';

import 'sound.dart';

/// 휴대폰이 내는 효과음. 무음이면 나지 않고, 듣던 음악을 끊지 않는다.
/// 짝이 되는 코드는 Sound.swift(아이폰)와 Sound.kt에 있다.
class PhoneSound implements Sound {
  const PhoneSound();

  static const _channel = MethodChannel('return_assistant/sound');

  @override
  void praise() => unawaited(_play());

  Future<void> _play() async {
    try {
      await _channel.invokeMethod<void>('praise');
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
