import 'package:riverpod/riverpod.dart';

import '../../domain/interface/port/late_notice.dart';
import '../../domain/value_object/verdict.dart';
import '../return_parts.dart';

final lateNoticeProvider = NotifierProvider<LateNoticeNotifier, ParkingIssue?>(
  LateNoticeNotifier.new,
);

/// 반납을 끝낸 뒤에 온 답 가운데 앱에서 알릴 문제. 없으면 null이다.
/// 시스템 알림을 거절한 사람도 앱에서는 보게 휴대폰의 알림과 따로 알린다.
class LateNoticeNotifier extends Notifier<ParkingIssue?> implements LateNotice {
  late LateNotice _device;
  String? _lastPhotoId;

  @override
  ParkingIssue? build() {
    _device = ref.watch(deviceNoticeProvider);
    return null;
  }

  /// 새 사진을 보면 앞 반납의 알림은 이 반납의 것으로 읽히므로 치운다.
  @override
  void waitFor(String photoId) {
    _lastPhotoId = photoId;
    clear();
    _device.waitFor(photoId);
  }

  @override
  void prepare() => _device.prepare();

  @override
  void entrust(String photoId, Set<ParkingIssue> issues) =>
      _device.entrust(photoId, issues);

  /// 새 사진을 찍은 뒤에 온 앞 반납의 문제도 같은 까닭으로 알리지 않는다.
  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    if (photoId != _lastPhotoId) issue = null;
    if (issue != null) _show(issue);
    _device.finish(photoId, issue: issue);
  }

  void clear() => _show(null);

  /// 답은 화면이 닫힌 뒤에도 온다.
  void _show(ParkingIssue? issue) {
    if (ref.mounted) state = issue;
  }
}
