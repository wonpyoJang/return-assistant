import '../entity/return_draft.dart';
import '../value_object/receipt.dart';

class ConnectionLost implements Exception {}

abstract interface class ReturnServer {
  /// 요금은 서버가 정한다. 같은 [ReturnDraft.returnId]에는 같은 영수증을 준다.
  Future<Receipt> finish(ReturnDraft draft);
}
