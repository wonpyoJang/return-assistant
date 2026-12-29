import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/fault_report/application/fault_report_cubit.dart';
import '../features/fault_report/domain/port/fault_server.dart';
import '../features/fault_report/ui/fault_report_view.dart';

/// 열 때마다 새 신고를 쓴다.
class FaultReportPage extends StatelessWidget {
  const FaultReportPage({required this.server, super.key});
  final FaultServer server;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => FaultReportCubit(server: server),
    child: Scaffold(
      body: SafeArea(
        child: FaultReportView(
          onClose: () => context.pop(false),
          onStopRiding: () => context.pop(true),
        ),
      ),
    ),
  );
}
