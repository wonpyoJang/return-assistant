import 'dart:async';

import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../../domain/entity/return_place.dart';
import '../place_search_parts.dart';
import 'chosen_place_notifier.dart';
import 'place_search_state.dart';
import 'recent_words_notifier.dart';

/// 화면을 닫으면 버려, 다시 열면 빈칸에서 시작한다.
final placeSearchProvider =
    NotifierProvider.autoDispose<PlaceSearchNotifier, PlaceSearchState>(
      PlaceSearchNotifier.new,
    );

class PlaceSearchNotifier extends Notifier<PlaceSearchState> {
  /// 글자를 칠 때마다 묻지 않으려고 멈출 때까지 기다리는 시간. 한글은 한
  /// 글자에도 여러 번 바뀐다. 써 보며 맞출 시작값이다.
  static const pause = Duration(milliseconds: 300);

  String _word = '';
  Timer? _waiting;

  /// 늦게 온 앞의 답이 새 답을 덮지 않게 가린다.
  int _turn = 0;

  @override
  PlaceSearchState build() {
    _word = '';
    ref
      ..onDispose(() => _waiting?.cancel())
      ..onBackOnline(retry);
    return const NoWord();
  }

  void type(String text) => _find(text.trim(), after: pause);

  /// 최근에 찾은 말을 고르면 더 적지 않으므로 바로 묻는다.
  void searchNow(String word) => _find(word.trim(), after: Duration.zero);

  void retry() {
    if (state is SearchFailed) _ask(after: Duration.zero);
  }

  /// 찾아서 고른 말만 남긴다. 적다 만 말은 다시 쓸 일이 없다.
  void choose(ReturnPlace place) {
    ref.read(chosenPlaceProvider.notifier).choose(place);
    if (state.shown case Found(:final word)) {
      unawaited(ref.read(recentWordsProvider.notifier).add(word));
    }
  }

  void _find(String word, {required Duration after}) {
    if (word == _word) return;
    _word = word;
    _ask(after: after);
  }

  void _ask({required Duration after}) {
    _waiting?.cancel();
    final turn = ++_turn;
    if (_word.isEmpty) {
      state = const NoWord();
      return;
    }
    state = Searching(shown: state.shown);
    _waiting = Timer(after, () => unawaited(_receive(turn, _word)));
  }

  Future<void> _receive(int turn, String word) async {
    final ref = this.ref;
    final found = await ref.read(placeServerProvider).search(word);
    if (!ref.mounted || turn != _turn) return;
    state = switch (found) {
      Ok(value: final places) => Found(word, places),
      Failed() => const SearchFailed(),
    };
  }
}
