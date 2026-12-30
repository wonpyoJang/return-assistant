import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/warning_sign.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import '../application/state/fault_report_notifier.dart';
import '../application/state/fault_report_state.dart';
import 'labels.dart';
import 'outcome/outcome_view.dart';
import 'shooting/shooting_step.dart';
import 'writing/writing_view.dart';

class FaultReportView extends ConsumerStatefulWidget {
  const FaultReportView({
    required this.camera,
    required this.onClose,
    required this.onStopRiding,
    super.key,
  });

  final Widget Function(ShootingStep step) camera;
  final VoidCallback onClose;
  final VoidCallback onStopRiding;

  @override
  ConsumerState<FaultReportView> createState() => _FaultReportViewState();
}

class _FaultReportViewState extends ConsumerState<FaultReportView> {
  bool _shooting = false;

  void _closeCamera() => setState(() => _shooting = false);

  @override
  Widget build(BuildContext context) {
    // 촬영하는 동안에도 여기서 보고 있어야 쓰던 신고가 남는다.
    final state = ref.watch(faultReportProvider);
    final notifier = ref.read(faultReportProvider.notifier);
    if (!_shooting) {
      return SafeArea(
        child: _Steps(
          state: state,
          notifier: notifier,
          onPhoto: () => setState(() => _shooting = true),
          onClose: widget.onClose,
          onStopRiding: widget.onStopRiding,
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, _) => _closeCamera(),
      child: AnnotatedRegion(
        value: SystemUiOverlayStyle.light,
        child: ColoredBox(
          color: DesignColors.camera,
          child: SafeArea(
            child: widget.camera((
              onPhoto: (path) {
                notifier.attach(path);
                _closeCamera();
              },
              onClose: _closeCamera,
            )),
          ),
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({
    required this.state,
    required this.notifier,
    required this.onPhoto,
    required this.onClose,
    required this.onStopRiding,
  });

  final FaultReportState state;
  final FaultReportNotifier notifier;
  final VoidCallback onPhoto;
  final VoidCallback onClose;
  final VoidCallback onStopRiding;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      // 보내다가 나가면 신고가 됐는지 알 수 없다.
      canPop: state is! SendingReport,
      child: switch (state) {
        WritingReport() || SendingReport() => WritingView(
          report: state.report,
          sending: state is SendingReport,
          onToggle: notifier.toggle,
          onPhoto: onPhoto,
          onSend: notifier.send,
          onClose: onClose,
        ),
        ReportNotSent(:final report) => OutcomeView(
          picture: const Icon(Icons.cloud_off),
          title: l10n.faultNotSentTitle,
          body: l10n.faultNotSentBody,
          report: report,
          button: l10n.faultSendAgain,
          onPressed: notifier.send,
          secondary: l10n.faultGiveUp,
          onSecondary: onClose,
        ),
        ReportSent(:final report) when report.shouldStopRiding => OutcomeView(
          picture: const WarningSign(),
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
          picture: const Icon(Icons.check),
          title: l10n.faultSentTitle,
          body: l10n.faultSentBody,
          report: report,
          button: l10n.doneButton,
          onPressed: onClose,
        ),
      },
    );
  }
}
