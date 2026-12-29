import 'package:bloc/bloc.dart';
import 'package:return_assistant/core/random_id.dart';

import '../domain/entity/fault_report.dart';
import '../domain/interface/port/fault_server.dart';
import '../domain/value_object/fault_part.dart';
import 'fault_report_state.dart';

class FaultReportCubit extends Cubit<FaultReportState> {
  FaultReportCubit({required this.server, String Function() newId = randomId})
    : super(WritingReport(FaultReport(newId())));

  final FaultServer server;

  void toggle(FaultPart part) {
    if (state case WritingReport(:final report)) {
      emit(WritingReport(report.toggle(part)));
    }
  }

  void attach(String photo) {
    if (state case WritingReport(:final report)) {
      emit(WritingReport(report.attach(photo)));
    }
  }

  /// 반납과 달리 저절로 다시 보내지 않는다. 이용자가 그만둘 수 있어야 한다.
  Future<void> send() async {
    final report = state.report;
    final ready = state is WritingReport || state is ReportNotSent;
    if (!ready || !report.canSend) return;
    emit(SendingReport(report));
    final failure = await server.send(report);
    if (isClosed) return;
    emit(failure == null ? ReportSent(report) : ReportNotSent(report));
  }
}
