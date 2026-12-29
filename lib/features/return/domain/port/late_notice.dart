import '../value_object/verdict.dart';

/// 반납을 먼저 끝낸 뒤에 온 AI의 답을 이용자에게 알린다.
/// 알리지 못해도 반납은 그대로 끝나야 하므로 오류를 밖으로 던지지 않는다.
abstract interface class LateNotice {
  /// 화면이 꺼져도 이 사진의 답을 받을 수 있게 붙들어 둔다.
  void waitFor(String photoId);

  /// 반납이 끝났는데 알릴 답이 아직 오는 중이면 불린다.
  /// 허락을 받아야 하는 기기는 까닭이 보이는 이때 묻는다.
  void prepare();

  /// 앱이 꺼져도 닿게, 답이 [issues] 가운데 하나면 알려 달라고 맡긴다.
  void entrust(String photoId, Set<ParkingIssue> issues);

  /// 그만 기다린다. [issue]가 있으면 이용자에게 알린다.
  void finish(String photoId, {ParkingIssue? issue});
}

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
