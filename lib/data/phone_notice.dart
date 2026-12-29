import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';

typedef NoticeWords = ({String title, String body});

/// 앱 안의 알림과 아이폰 시스템 알림. 짝이 되는 코드는 ios/Runner/LateNotice.swift에 있다.
class PhoneNotice implements LateNotice {
  PhoneNotice(this.words);

  /// 기다리는 사이 언어가 바뀔 수 있어 알릴 때 묻는다.
  final NoticeWords Function(ParkingIssue issue) words;

  /// 앱 안에 띄울 문제. 시스템 알림을 거절한 사람도 앱에서는 본다.
  final inApp = ValueNotifier<ParkingIssue?>(null);

  static const _channel = MethodChannel('return_assistant/late_notice');

  /// 허용 창이 까닭을 적은 글을 가리므로 읽을 틈을 먼저 준다.
  static const _readingTime = Duration(seconds: 2);

  /// 이미 정한 사람에게는 iOS가 다시 묻지 않는다.
  @override
  void prepare() =>
      unawaited(Future.delayed(_readingTime, () => _call('askPermission')));

  /// 새 사진을 보면 앞 반납의 알림은 이 반납의 것으로 읽히므로 치운다.
  @override
  void waitFor(String photoId) {
    inApp.value = null;
    unawaited(_call('waitFor', {'id': photoId}));
  }

  /// 앱을 보고 있으면 iOS가 시스템 알림을 숨기므로 두 번 보이지 않는다.
  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    if (issue != null) {
      inApp.value = issue;
      unawaited(HapticFeedback.warningNotification());
    }
    final (:title, :body) = issue == null
        ? (title: null, body: null)
        : words(issue);
    unawaited(_call('finish', {'id': photoId, 'title': ?title, 'body': ?body}));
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
