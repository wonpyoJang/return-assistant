import 'package:return_assistant/core/random_id.dart';
import 'package:riverpod/riverpod.dart';

import '../../domain/entity/fault_report.dart';
import '../../domain/value_object/fault_part.dart';
import '../fault_report_parts.dart';
import 'fault_report_state.dart';

/// 보는 화면이 없어지면 상태를 버려, 다시 열면 새 신고를 쓴다.
final faultReportProvider =
    NotifierProvider.autoDispose<FaultReportNotifier, FaultReportState>(
      FaultReportNotifier.new,
    );

class FaultReportNotifier extends Notifier<FaultReportState> {
  FaultReportNotifier({this.newId = randomId});

  final String Function() newId;

  @override
  FaultReportState build() => WritingReport(FaultReport(newId()));

  void toggle(FaultPart part) {
    if (state case WritingReport(:final report)) {
      state = WritingReport(report.toggle(part));
    }
  }

  void attach(String photo) {
    if (state case WritingReport(:final report)) {
      state = WritingReport(report.attach(photo));
    }
  }

  /// 반납과 달리 저절로 다시 보내지 않는다. 이용자가 그만둘 수 있어야 한다.
  Future<void> send() async {
    final report = state.report;
    final ready = state is WritingReport || state is ReportNotSent;
    if (!ready || !report.canSend) return;
    state = SendingReport(report);
    final failure = await ref.read(faultServerProvider).send(report);
    if (!ref.mounted) return;
    state = failure == null ? ReportSent(report) : ReportNotSent(report);
  }
}
