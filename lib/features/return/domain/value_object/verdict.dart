import 'package:equatable/equatable.dart';

/// 앞에 적은 문제일수록 먼저 알린다.
enum ParkingIssue {
  tactilePaving,
  crosswalk,
  road,
  fallen,
  noVehicle;

  bool get needsMove => this != noVehicle;
}

class Verdict extends Equatable {
  const Verdict({this.issues = const {}, required this.confidence});

  /// 사진에서 함께 보인 문제 모두. 비었으면 잘 세웠다는 판정이다.
  final Set<ParkingIssue> issues;
  final double confidence;

  /// 이용자에게 알릴 문제 하나.
  ParkingIssue? get issue =>
      ParkingIssue.values.where(issues.contains).firstOrNull;

  @override
  List<Object?> get props => [issues, confidence];
}
