import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/core/result.dart';

import '../dto/recent_words_dto.dart';

/// 최근에 찾은 말을 저장하는 이름과 모양을 아는 단 한 곳.
class RecentWordsClient {
  RecentWordsClient(this._prefs);

  static const _key = 'recent_place_words';

  final PrefsClient _prefs;

  /// 저장한 것이 없으면 [Ok]에 null이 들어 있다.
  Future<Result<RecentWordsDto?, PrefsFailure>> read() async =>
      switch (await _prefs.read(_key)) {
        Ok(value: null) => const Ok(null),
        Ok(value: final json?) => _parse(json),
        Failed(:final failure) => Failed(failure),
      };

  Future<PrefsFailure?> write(RecentWordsDto words) =>
      _prefs.write(_key, words.toJson());

  Future<PrefsFailure?> remove() => _prefs.remove(_key);

  Result<RecentWordsDto?, PrefsFailure> _parse(Map<String, dynamic> json) {
    try {
      return Ok(RecentWordsDto.fromJson(json));
    } on FormatException catch (cause) {
      _prefs.log('read $_key: ${cause.message}');
      return const Failed(PrefsFailure.unreadable);
    }
  }
}
