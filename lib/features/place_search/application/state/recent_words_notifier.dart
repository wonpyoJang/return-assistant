import 'package:riverpod/riverpod.dart';

import '../../domain/value_object/recent_words.dart';
import '../place_search_parts.dart';

final recentWordsProvider =
    AsyncNotifierProvider<RecentWordsNotifier, RecentWords>(
      RecentWordsNotifier.new,
    );

class RecentWordsNotifier extends AsyncNotifier<RecentWords> {
  @override
  Future<RecentWords> build() =>
      ref.watch(recentWordsRepositoryProvider).load();

  Future<void> add(String word) => _change((now) => now.add(word));

  Future<void> remove(String word) => _change((now) => now.remove(word));

  Future<void> clear() => _change((_) => const RecentWords());

  /// 다 읽기 전에 바꾸면 저장해 둔 말을 잃으므로 기다렸다가 바꾼다.
  Future<void> _change(RecentWords Function(RecentWords now) change) async {
    final ref = this.ref;
    await future;
    if (!ref.mounted) return;
    // 기다리는 사이 다른 말이 더해졌을 수 있어 지금 값을 바꾼다.
    final now = change(state.requireValue);
    state = AsyncData(now);
    await ref.read(recentWordsRepositoryProvider).save(now);
  }
}
