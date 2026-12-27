import 'dart:math';

enum ParkingIssue {
  tactilePaving('점자블록을 막고 있어요', '점자블록 밖으로 옮겨 주세요'),
  crosswalk('횡단보도 앞을 막고 있어요', '횡단보도에서 떨어진 곳으로 옮겨 주세요'),
  road('차도에 세워져 있어요', '보도 가장자리로 옮겨 주세요'),
  fallen('쓰러져 있어요', '똑바로 세워 주세요'),
  noVehicle('자전거나 킥보드가\n보이지 않아요', '기기와 바닥이 모두 보이게 찍어 주세요', needsMove: false);

  const ParkingIssue(this.title, this.guide, {this.needsMove = true});
  final String title;
  final String guide;
  final bool needsMove;
}

/// [issue]가 없으면 잘 세웠다는 판정이다.
class Verdict {
  const Verdict({this.issue, required this.confidence});
  final ParkingIssue? issue;
  final double confidence;
}

/// [path]가 없으면 사진을 찍지 못한 것이다.
class ParkingPhoto {
  const ParkingPhoto(this.id, {this.path, this.returnId});
  final String id;
  final String? path;

  /// 다시 찍은 사진들이 같은 반납의 것임을 서버가 알아보게 하는 번호.
  final String? returnId;

  ParkingPhoto of(String returnId) =>
      ParkingPhoto(id, path: path, returnId: returnId);

  /// 서버가 사진과 반납 결과를 잇는 번호. 예: 20261227T043807-c643a8de
  static String newId(DateTime now) {
    final time = now.toUtc().toIso8601String().substring(0, 19);
    final random = Random.secure();
    final tail = List.generate(4, (_) {
      return random.nextInt(256).toRadixString(16).padLeft(2, '0');
    }).join();
    return '${time.replaceAll(RegExp('[-:]'), '')}-$tail';
  }
}

abstract interface class ParkingJudge {
  Future<Verdict> judge(ParkingPhoto photo);
}
