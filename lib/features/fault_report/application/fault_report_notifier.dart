import 'package:return_assistant/core/random_id.dart';
import 'package:riverpod/riverpod.dart';

import '../domain/entity/fault_report.dart';
import '../domain/interface/port/fault_server.dart';
import '../domain/value_object/fault_part.dart';
import 'fault_report_state.dart';

/// 웹 데모처럼 다른 `ProviderScope` 안에서도 바꿀 수 있게 `dependencies`를 적는다.
/// 진짜와 가짜 가운데 무엇을 쓸지는 `lib/app/`이 정해 넣는다.
final faultServerProvider = Provider<FaultServer>(
  (_) => throw StateError('faultServerProvider에 서버를 넣어야 한다'),
  dependencies: const [],
);

/// 보는 화면이 없어지면 상태를 버려, 다시 열면 새 신고를 쓴다.
final faultReportProvider =
    NotifierProvider.autoDispose<FaultReportNotifier, FaultReportState>(
      FaultReportNotifier.new,
      dependencies: [faultServerProvider],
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
