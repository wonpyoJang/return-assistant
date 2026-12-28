import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';
import '../l10n/labels.dart';

/// 아이폰 알림. 짝이 되는 코드는 ios/Runner/LateNotice.swift에 있다.
class PhoneNotice implements LateNotice {
  PhoneNotice(this.l10n);

  /// 기다리는 사이 언어가 바뀔 수 있어 알릴 때 묻는다.
  final AppLocalizations Function() l10n;

  static const _channel = MethodChannel('return_assistant/late_notice');

  /// 허락을 이보다 오래 기다리면 알려도 이미 떠난 뒤다.
  static const _askLimit = Duration(seconds: 10);
  Future<void>? _asking;

  /// 허용 창이 까닭을 적은 글을 가리므로 읽을 틈을 먼저 준다.
  static const _readingTime = Duration(seconds: 2);

  /// 이미 정한 사람에게는 iOS가 다시 묻지 않는다.
  @override
  void prepare() =>
      _asking = Future.delayed(_readingTime, () => _call('askPermission'));

  @override
  void waitFor(String photoId) => unawaited(_call('waitFor', {'id': photoId}));

  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    unawaited(_finish(photoId, issue));
  }

  Future<void> _finish(String photoId, ParkingIssue? issue) async {
    var tell = issue;
    if (issue != null) {
      await _asking?.timeout(_askLimit, onTimeout: () => tell = null);
    }
    final text = switch (tell) {
      null => const <String, String>{},
      final issue => {
        'title': l10n().issueTitle(issue),
        'body': l10n().issueLate(issue),
      },
    };
    await _call('finish', {'id': photoId, ...text});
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
