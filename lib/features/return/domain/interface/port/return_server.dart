import 'package:return_assistant/core/result.dart';

import '../../entity/return_draft.dart';
import '../../value_object/receipt.dart';

typedef ReturnResult = Result<Receipt, Failure>;

abstract interface class ReturnServer {
  /// 요금은 서버가 정한다. 같은 [ReturnDraft.returnId]에는 같은 영수증을 준다.
  /// 실패해도 서버가 받았을 수 있으므로 같은 번호로 다시 보낸다.
  /// 누른 때나 사진이 처음과 다르면 [Failure.conflict]로 거절한다.
  Future<ReturnResult> finish(ReturnDraft draft);
}
