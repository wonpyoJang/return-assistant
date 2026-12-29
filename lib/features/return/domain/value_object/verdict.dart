enum ParkingIssue {
  tactilePaving,
  crosswalk,
  road,
  fallen,
  noVehicle;

  bool get needsMove => this != noVehicle;
}

/// [issue]가 없으면 잘 세웠다는 판정이다.
class Verdict {
  const Verdict({this.issue, required this.confidence});
  final ParkingIssue? issue;
  final double confidence;
}
