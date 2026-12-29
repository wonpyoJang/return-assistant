import 'package:return_assistant/core/result.dart';

import '../../domain/interface/repository/recent_words_repository.dart';
import '../../domain/value_object/recent_words.dart';
import '../dto/recent_words_dto.dart';
import 'recent_words_client.dart';

/// 휴대폰에 보관한다. 없어도 찾을 수 있으므로 실패를 알리지 않는다. 까닭은
/// 로그에 남아 있다.
class DeviceRecentWords implements RecentWordsRepository {
  DeviceRecentWords(this._client);

  final RecentWordsClient _client;

  @override
  Future<RecentWords> load() async => switch (await _client.read()) {
    Ok(value: final dto?) => dto.toRecentWords(),
    Ok() || Failed() => const RecentWords(),
  };

  /// 모두 지우면 저장한 자리도 없앤다.
  @override
  Future<void> save(RecentWords recent) => recent.words.isEmpty
      ? _client.remove()
      : _client.write(RecentWordsDto.of(recent));
}
