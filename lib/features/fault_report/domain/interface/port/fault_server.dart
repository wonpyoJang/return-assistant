import 'package:return_assistant/core/result.dart';

import '../../entity/fault_report.dart';

abstract interface class FaultServer {
  /// 받았으면 null이다. 실패해도 서버가 받았을 수 있으므로 같은 번호로 다시
  /// 보낸다.
  Future<Failure?> send(FaultReport report);
}
