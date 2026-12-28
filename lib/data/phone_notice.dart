import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';
import '../l10n/labels.dart';

/// 아이폰 알림. 짝이 되는 코드는 ios/Runner/LateNotice.swift에 있다.
class PhoneNotice implements LateNotice {
  const PhoneNotice(this.l10n);

  /// 기다리는 사이 언어가 바뀔 수 있어 알릴 때 묻는다.
  final AppLocalizations Function() l10n;

  static const _channel = MethodChannel('return_assistant/late_notice');

  Future<void> askPermission() => _call('askPermission');

  @override
  void waitFor(String photoId) => unawaited(_call('waitFor', {'id': photoId}));

  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    final text = issue == null
        ? const <String, String>{}
        : {'title': l10n().issueTitle(issue), 'body': l10n().issueLate(issue)};
    unawaited(_call('finish', {'id': photoId, ...text}));
  }

  /// 알림이 고장 나거나 안드로이드처럼 아직 없어도 반납은 이어 간다.
  Future<void> _call(String method, [Map<String, String>? values]) async {
    try {
      await _channel.invokeMethod<Object?>(method, values);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
