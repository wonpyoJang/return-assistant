import 'dart:math';

import 'package:return_assistant/core/result.dart';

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

typedef JudgeResult = Result<Verdict, Failure>;

abstract interface class ParkingJudge {
  Future<JudgeResult> judge(ParkingPhoto photo);
}
