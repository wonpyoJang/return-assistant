import 'package:equatable/equatable.dart';

/// 이용자가 할 일: 옮기기, 세우기, 다시 찍기.
enum IssueFamily { place, posture, photo }

/// 앞에 적은 문제일수록 먼저 알린다. `other`로 시작하는 것은 서버가 새로
/// 알아보게 된 문제를 이 앱이 모를 때 쓴다.
enum ParkingIssue {
  tactilePaving(.place, 'tactile'),
  crosswalk(.place, 'crosswalk'),
  road(.place, 'road'),
  otherPlace(.place, null),
  fallen(.posture, 'fallen'),
  otherPosture(.posture, null),
  noVehicle(.photo, 'missing'),
  otherPhoto(.photo, null);

  const ParkingIssue(this.family, this.code);

  /// 모르는 문제도 버리지 않는다. 버리면 잘못 세운 것을 칭찬하게 된다.
  factory ParkingIssue.of(String code, IssueFamily family) =>
      values.where((issue) => issue.code == code).firstOrNull ??
      switch (family) {
        .place => otherPlace,
        .posture => otherPosture,
        .photo => otherPhoto,
      };

  final IssueFamily family;

  /// `tool/judge/issues.json`의 이름.
  final String? code;

  bool get needsMove => family != .photo;
}

class Verdict extends Equatable {
  const Verdict({this.issues = const {}, required this.confidence});

  /// 사진에서 함께 보인 문제 모두. 비었으면 잘 세웠다는 판정이다.
  final Set<ParkingIssue> issues;
  final double confidence;

  /// 이용자에게 알릴 문제 하나.
  ParkingIssue? get issue =>
      ParkingIssue.values.where(issues.contains).firstOrNull;

  /// 함께 고쳐야 다시 찍었을 때 또 걸리지 않는 나머지 문제.
  Set<ParkingIssue> get others => {
    for (final other in ParkingIssue.values)
      if (other != issue && other.needsMove && issues.contains(other)) other,
  };

  @override
  List<Object?> get props => [issues, confidence];
}
