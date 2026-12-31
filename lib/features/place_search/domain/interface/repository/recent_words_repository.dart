import '../../value_object/recent_words.dart';

/// 어디로 가려 했는지 드러나는 말이라 서버로 보내지 않고 휴대폰에만 둔다.
abstract interface class RecentWordsRepository {
  Future<RecentWords> load();
  Future<void> save(RecentWords words);
}
