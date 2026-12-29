import 'package:return_assistant/core/result.dart';

import '../../entity/parking_photo.dart';
import '../../value_object/verdict.dart';

typedef JudgeResult = Result<Verdict, Failure>;

abstract interface class ParkingJudge {
  Future<JudgeResult> judge(ParkingPhoto photo);
}
