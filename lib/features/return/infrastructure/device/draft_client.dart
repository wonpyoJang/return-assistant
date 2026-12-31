import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/core/result.dart';

import '../dto/draft_dto.dart';

/// 끝내지 못한 반납을 저장하는 이름과 모양을 아는 단 한 곳.
class DraftClient {
  DraftClient(this._prefs);

  static const _key = 'return_draft';

  final PrefsClient _prefs;

  /// 저장한 것이 없으면 [Ok]에 null이 들어 있다.
  Future<Result<DraftDto?, PrefsFailure>> read() async =>
      switch (await _prefs.read(_key)) {
        Ok(value: null) => const Ok(null),
        Ok(value: final json?) => _parse(json),
        Failed(:final failure) => Failed(failure),
      };

  Future<PrefsFailure?> write(DraftDto draft) =>
      _prefs.write(_key, draft.toJson());

  Future<PrefsFailure?> remove() => _prefs.remove(_key);

  Result<DraftDto?, PrefsFailure> _parse(Map<String, dynamic> json) {
    try {
      return Ok(DraftDto.fromJson(json));
    } on FormatException catch (cause) {
      _prefs.log('read $_key: ${cause.message}');
      return const Failed(PrefsFailure.unreadable);
    }
  }
}
