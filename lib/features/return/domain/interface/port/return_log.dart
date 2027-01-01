import '../../entity/return_draft.dart';
import '../../value_object/receipt.dart';
import '../../value_object/verdict.dart';

/// 끝난 반납을 남기는 곳. 실패해도 반납은 이미 끝났으므로 알리지 않는다.
abstract interface class ReturnLog {
  /// 이용자가 낸 사진을 남긴다. 보내기 전에 앱이 꺼져도 사진은 남아 있도록
  /// [add]보다 먼저 부른다.
  void keepPhoto(String returnId, String path);

  /// 남긴 사진. 이용자가 기록을 지웠거나 읽지 못하면 null이다.
  Future<List<int>?> photo(String returnId);

  void add(ReturnDraft draft, Receipt receipt);

  /// 늦은 답으로 확인된 문제를 이미 남긴 반납에 적는다.
  void correct(String returnId, Set<ParkingIssue> issues);
}
