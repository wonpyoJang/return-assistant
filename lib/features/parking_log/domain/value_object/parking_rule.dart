/// 주차 점수를 이루는 네 가지. 모두 지키면 100점이다.
enum ParkingRule {
  tactilePaving(40),
  crosswalk(30),
  road(20),
  upright(10);

  const ParkingRule(this.points);
  final int points;
}
