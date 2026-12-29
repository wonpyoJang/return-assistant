import '../../entity/return_draft.dart';

/// 끝내지 못한 반납. 앱이 꺼져도 이어 갈 수 있게 하나만 보관한다.
abstract interface class DraftRepository {
  Future<ReturnDraft?> load();
  Future<void> save(ReturnDraft draft);
  Future<void> clear();
}
