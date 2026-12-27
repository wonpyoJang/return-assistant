enum ParkingIssue {
  tactilePaving('점자블록을 막고 있어요', '점자블록 밖으로 옮겨 주세요'),
  crosswalk('횡단보도 앞을 막고 있어요', '횡단보도에서 떨어진 곳으로 옮겨 주세요'),
  road('차도에 세워져 있어요', '보도 가장자리로 옮겨 주세요'),
  fallen('쓰러져 있어요', '똑바로 세워 주세요');

  const ParkingIssue(this.title, this.guide);
  final String title;
  final String guide;
}

/// [issue]가 없으면 잘 세웠다는 판정이다.
class Verdict {
  const Verdict({this.issue, required this.confidence});
  final ParkingIssue? issue;
  final double confidence;
}

/// [path]가 없으면 사진을 찍지 못한 것이다.
class ParkingPhoto {
  const ParkingPhoto(this.id, {this.path});
  final String id;
  final String? path;
}

abstract interface class ParkingJudge {
  Future<Verdict> judge(ParkingPhoto photo);
}
