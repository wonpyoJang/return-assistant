import '../entity/return_draft.dart';

abstract interface class DraftStore {
  Future<ReturnDraft?> load();
  Future<void> save(ReturnDraft draft);
  Future<void> clear();
}
