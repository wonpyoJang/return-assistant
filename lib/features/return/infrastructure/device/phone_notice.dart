import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../domain/interface/port/late_notice.dart';
import '../../domain/value_object/verdict.dart';
import '../dto/notice_dto.dart';

/// 휴대폰의 시스템 알림과 진동. 앱 안의 배너는 화면이 띄운다.
/// 짝이 되는 코드는 LateNotice.swift(아이폰)와 LateNotice.kt에 있다.
class PhoneNotice implements LateNotice {
  PhoneNotice(this.words);

  /// 기다리는 사이 언어가 바뀔 수 있어 알릴 때 묻는다.
  final NoticeWords Function(ParkingIssue issue) words;

  static const _channel = MethodChannel('return_assistant/late_notice');

  /// 허용 창이 까닭을 적은 글을 가리므로 읽을 틈을 먼저 준다.
  static const _readingTime = Duration(seconds: 2);

  /// 이미 정한 사람에게는 휴대폰이 다시 묻지 않는다.
  @override
  void prepare() => unawaited(
    Future.delayed(_readingTime, () => _call<void>('askPermission')),
  );

  @override
  void waitFor(String photoId) =>
      unawaited(_call<void>('waitFor', {'id': photoId}));

  /// 서버에 맡기는 일은 `ServerNotice`가 한다.
  @override
  void entrust(String photoId, Set<ParkingIssue> issues) {}

  /// 애플이나 구글이 이 휴대폰에 준 푸시 주소. 바뀔 수 있어 앱에 저장하지 않는다.
  /// 푸시 설정 없이 만든 앱이거나 아직 받지 못했으면 null이다.
  Future<PushAddress?> pushAddress() async {
    final device = await _call<String>('pushAddress');
    if (device == null) return null;
    final android = defaultTargetPlatform == TargetPlatform.android;
    return (device: device, os: android ? PushOs.android : PushOs.ios);
  }

  /// 앱을 보고 있으면 시스템 알림은 뜨지 않으므로 두 번 보이지 않는다.
  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    // 옮길 것이 없는 답으로 다른 일을 하는 사람을 부르지 않는다.
    if (issue case final seen? when !seen.needsMove) issue = null;
    if (issue != null) unawaited(HapticFeedback.warningNotification());
    final (:title, :body) = issue == null
        ? (title: null, body: null)
        : words(issue);
    unawaited(
      _call<void>('finish', {'id': photoId, 'title': ?title, 'body': ?body}),
    );
  }

  /// 알림이 고장 나거나 웹처럼 없어도 반납은 이어 간다.
  Future<T?> _call<T>(String method, [Map<String, String>? values]) async {
    try {
      return await _channel.invokeMethod<T>(method, values);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
