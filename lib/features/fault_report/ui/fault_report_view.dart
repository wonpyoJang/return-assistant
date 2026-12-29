import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../application/fault_report_cubit.dart';
import '../application/fault_report_state.dart';
import 'labels.dart';
import 'outcome/outcome_view.dart';
import 'writing/writing_view.dart';

class FaultReportView extends StatelessWidget {
  const FaultReportView({
    required this.onClose,
    required this.onStopRiding,
    super.key,
  });

  final VoidCallback onClose;
  final VoidCallback onStopRiding;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FaultReportCubit>();
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<FaultReportCubit, FaultReportState>(
      builder: (context, state) => PopScope(
        // 보내다가 나가면 신고가 됐는지 알 수 없다.
        canPop: state is! SendingReport,
        child: switch (state) {
          WritingReport() || SendingReport() => WritingView(
            report: state.report,
            sending: state is SendingReport,
            onToggle: cubit.toggle,
            onSend: cubit.send,
            onClose: onClose,
          ),
          ReportNotSent(:final report) => OutcomeView(
            icon: Icons.cloud_off,
            title: l10n.faultNotSentTitle,
            body: l10n.faultNotSentBody,
            report: report,
            button: l10n.faultSendAgain,
            onPressed: cubit.send,
            secondary: l10n.faultGiveUp,
            onSecondary: onClose,
          ),
          ReportSent(:final report) when report.shouldStopRiding => OutcomeView(
            icon: Icons.warning_rounded,
            urgent: true,
            title: l10n.faultStopTitle,
            body: l10n.faultStopBody,
            report: report,
            button: l10n.returnButton,
            onPressed: onStopRiding,
            secondary: l10n.faultBackToRide,
            onSecondary: onClose,
          ),
          ReportSent(:final report) => OutcomeView(
            icon: Icons.check,
            title: l10n.faultSentTitle,
            body: l10n.faultSentBody,
            report: report,
            button: l10n.doneButton,
            onPressed: onClose,
          ),
        },
      ),
    );
  }
}
