import '../../entity/return_draft.dart';
import '../../value_object/receipt.dart';
import '../../value_object/verdict.dart';

/// 끝난 반납을 남기는 곳. 실패해도 반납은 이미 끝났으므로 알리지 않는다.
abstract interface class ReturnLog {
  void add(ReturnDraft draft, Receipt receipt);

  /// 늦은 답으로 확인된 문제를 이미 남긴 반납에 적는다.
  void correct(String returnId, Set<ParkingIssue> issues);
}
