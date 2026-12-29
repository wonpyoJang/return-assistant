import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/fault_report/application/fault_report_notifier.dart';
import '../features/fault_report/domain/interface/port/fault_server.dart';
import '../features/fault_report/ui/fault_report_view.dart';
import '../features/fault_report/ui/shooting/shooting_step.dart';

/// 열 때마다 새 신고를 쓴다.
class FaultReportPage extends StatelessWidget {
  const FaultReportPage({
    required this.server,
    required this.camera,
    super.key,
  });

  final FaultServer server;
  final Widget Function(ShootingStep step) camera;

  @override
  Widget build(BuildContext context) => ProviderScope(
    overrides: [faultServerProvider.overrideWithValue(server)],
    child: Scaffold(
      body: FaultReportView(
        camera: camera,
        onClose: () => context.pop(false),
        onStopRiding: () => context.pop(true),
      ),
    ),
  );
}
