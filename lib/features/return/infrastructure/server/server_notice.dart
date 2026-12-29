import 'dart:async';
import 'dart:convert';

import 'package:return_assistant/core/api_client.dart';

import '../../domain/port/late_notice.dart';
import '../../domain/value_object/verdict.dart';
import '../dto/notice_dto.dart';

/// 늦은 답을 기기에서 알리면서, 앱이 꺼질 때를 대비해 서버에도 맡긴다.
class ServerNotice implements LateNotice {
  ServerNotice(
    this._api, {
    required this.device,
    required this.address,
    required this.words,
  });

  /// 서버는 답을 기다렸다가 답하므로 그보다 먼저 끊지 않는다.
  static const _waitLimit = Duration(seconds: 35);

  final ApiClient _api;
  final LateNotice device;
  final Future<String?> Function() address;
  final NoticeWords Function(ParkingIssue issue) words;

  @override
  void waitFor(String photoId) => device.waitFor(photoId);

  @override
  void prepare() => device.prepare();

  @override
  void finish(String photoId, {ParkingIssue? issue}) =>
      device.finish(photoId, issue: issue);

  /// 맡기지 못해도 앱이 살아 있으면 [device]가 알린다.
  @override
  void entrust(String photoId, Set<ParkingIssue> issues) {
    device.entrust(photoId, issues);
    final notices = {
      for (final issue in issues)
        if (issue.needsMove) issue: words(issue),
    };
    if (notices.isNotEmpty) unawaited(_ask(photoId, notices));
  }

  Future<void> _ask(
    String photoId,
    Map<ParkingIssue, NoticeWords> notices,
  ) async {
    final to = await address();
    if (to == null) return;
    final request = NoticeRequestDto(
      photoId: photoId,
      device: to,
      notices: notices,
    );
    await _api.postBytesOnce(
      'notice',
      utf8.encode(jsonEncode(request.toJson())),
      limit: _waitLimit,
    );
  }
}
