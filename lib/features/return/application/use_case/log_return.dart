import '../../domain/entity/parking_photo.dart';
import '../../domain/entity/return_draft.dart';
import '../../domain/interface/port/return_log.dart';
import '../../domain/value_object/receipt.dart';
import '../../domain/value_object/verdict.dart';

/// 끝난 반납과 늦은 답을 한 기록으로 합친다. 둘은 어느 쪽이 먼저 올지
/// 모른다. 주행마다 새로 만들어, 새로 탄 뒤에 온 답도 앞 반납에 적는다.
class LogReturn {
  LogReturn(this._log);

  final ReturnLog _log;
  String? _logged;
  Set<ParkingIssue>? _late;

  /// 찍지 못한 사진이면 남길 것이 없다.
  void keepPhoto(ReturnDraft draft, ParkingPhoto photo) {
    if (photo.path case final path?) _log.keepPhoto(draft.returnId, path);
  }

  void call(ReturnDraft draft, Receipt receipt) {
    _log.add(draft, receipt);
    _logged = draft.returnId;
    _correct();
  }

  /// [issues]가 null이면 늦은 답으로도 확인하지 못한 것이다.
  void hearLate(Set<ParkingIssue>? issues) {
    _late = issues;
    _correct();
  }

  void _correct() {
    if ((_logged, _late) case (final returnId?, final issues?)) {
      _log.correct(returnId, issues);
    }
  }
}
