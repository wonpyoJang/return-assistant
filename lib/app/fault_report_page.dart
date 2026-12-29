import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/fault_report/ui/fault_report_view.dart';
import '../features/fault_report/ui/shooting/fault_camera.dart';
import '../features/fault_report/ui/shooting/shooting_step.dart';

/// 열 때마다 새 신고를 쓴다. [camera]를 넘기지 않으면 진짜 카메라를 켠다.
class FaultReportPage extends StatelessWidget {
  const FaultReportPage({this.camera, super.key});

  final Widget Function(ShootingStep step)? camera;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FaultReportView(
      camera: camera ?? (step) => FaultCamera(step: step),
      onClose: () => context.pop(false),
      onStopRiding: () => context.pop(true),
    ),
  );
}
