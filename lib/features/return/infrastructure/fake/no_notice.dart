import '../../domain/interface/port/late_notice.dart';
import '../../domain/value_object/verdict.dart';

/// 알릴 방법이 없는 휴대폰에서 쓴다.
class NoNotice implements LateNotice {
  const NoNotice();

  @override
  void waitFor(String photoId) {}

  @override
  void prepare() {}

  @override
  void entrust(String photoId, Set<ParkingIssue> issues) {}

  @override
  void finish(String photoId, {ParkingIssue? issue}) {}
}
