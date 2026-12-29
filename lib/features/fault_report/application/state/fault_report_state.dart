import 'package:equatable/equatable.dart';

import '../../domain/entity/fault_report.dart';

/// 어느 단계에서나 [report]를 들고 있어 실패해도 고른 내용을 잃지 않는다.
sealed class FaultReportState extends Equatable {
  const FaultReportState(this.report);
  final FaultReport report;

  @override
  List<Object?> get props => [report];
}

class WritingReport extends FaultReportState {
  const WritingReport(super.report);
}

class SendingReport extends FaultReportState {
  const SendingReport(super.report);
}

class ReportNotSent extends FaultReportState {
  const ReportNotSent(super.report);
}

class ReportSent extends FaultReportState {
  const ReportSent(super.report);
}
