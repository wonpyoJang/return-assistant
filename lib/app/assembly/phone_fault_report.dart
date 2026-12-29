import 'package:flutter/widgets.dart';

import '../../features/fault_report/infrastructure/fake/fake_fault_server.dart';
import '../../features/fault_report/ui/shooting/fault_camera.dart';
import '../fault_report_page.dart';

/// 아이폰 앱의 고장 신고 화면. 카메라는 진짜, 신고를 받는 서버는 가짜다.
WidgetBuilder phoneFaultReport() {
  final server = FakeFaultServer();
  return (_) => FaultReportPage(
    server: server,
    camera: (step) => FaultCamera(step: step),
  );
}
