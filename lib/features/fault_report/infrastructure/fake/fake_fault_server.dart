import 'package:return_assistant/core/result.dart';

import '../../domain/entity/fault_report.dart';
import '../../domain/interface/port/fault_server.dart';

/// 신고를 받을 진짜 서버가 없어 휴대폰의 메모리에만 둔다.
class FakeFaultServer implements FaultServer {
  FakeFaultServer({this.isOffline = _online});

  final bool Function() isOffline;
  final reports = <String, FaultReport>{};

  @override
  Future<Failure?> send(FaultReport report) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (isOffline()) return Failure.unreachable;
    reports[report.id] = report;
    return null;
  }

  static bool _online() => false;
}
