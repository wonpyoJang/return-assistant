import 'parking_judge.dart';

/// 반납을 먼저 끝낸 뒤에 온 AI의 답을 이용자에게 알린다.
/// 알리지 못해도 반납은 그대로 끝나야 하므로 오류를 밖으로 던지지 않는다.
abstract interface class LateNotice {
  /// 화면이 꺼져도 이 사진의 답을 받을 수 있게 붙들어 둔다.
  void waitFor(String photoId);

  /// 그만 기다린다. [issue]가 있으면 이용자에게 알린다.
  void finish(String photoId, {ParkingIssue? issue});
}

class NoNotice implements LateNotice {
  const NoNotice();

  @override
  void waitFor(String photoId) {}

  @override
  void finish(String photoId, {ParkingIssue? issue}) {}
}

String lateNoticeBody(ParkingIssue issue) =>
    '아직 근처라면 ${issue.guide}. 요금은 더 늘지 않아요.';
