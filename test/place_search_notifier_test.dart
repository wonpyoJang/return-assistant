import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/place_search/application/place_search_parts.dart';
import 'package:return_assistant/features/place_search/application/state/chosen_place_notifier.dart';
import 'package:return_assistant/features/place_search/application/state/place_search_notifier.dart';
import 'package:return_assistant/features/place_search/application/state/place_search_state.dart';
import 'package:return_assistant/features/place_search/application/state/recent_words_notifier.dart';
import 'package:return_assistant/features/place_search/domain/entity/return_place.dart';
import 'package:return_assistant/features/place_search/domain/interface/port/place_server.dart';
import 'package:return_assistant/features/place_search/domain/interface/repository/recent_words_repository.dart';
import 'package:return_assistant/features/place_search/domain/value_object/recent_words.dart';
import 'package:riverpod/riverpod.dart';

typedef _Answer = Result<List<ReturnPlace>, Failure>;

/// 답을 줄 때까지 붙들어 둔다.
class _Server implements PlaceServer {
  final asked = <String>[];
  final _replies = <Completer<_Answer>>[];

  @override
  Future<_Answer> search(String word) {
    asked.add(word);
    _replies.add(Completer());
    return _replies.last.future;
  }

  @override
  Future<_Answer> near({required int limit}) => throw UnimplementedError();

  void answer(int turn, _Answer answer) => _replies[turn].complete(answer);
}

class _Memory implements RecentWordsRepository {
  RecentWords saved = const RecentWords(['a']);

  @override
  Future<RecentWords> load() async => saved;

  @override
  Future<void> save(RecentWords words) async => saved = words;
}

void main() {
  const tree = ReturnPlace('1', name: 'tree', detail: '', meters: 1);
  const park = ReturnPlace('2', name: 'park', detail: '', meters: 2);
  late _Server server;
  late _Memory memory;
  late ProviderContainer app;
  late ProviderSubscription<PlaceSearchState> screen;
  late PlaceSearchNotifier notifier;

  /// 시간을 손으로 움직인다.
  void run(String name, void Function(FakeAsync time) body) {
    test(name, () {
      fakeAsync((time) {
        server = _Server();
        memory = _Memory();
        app = ProviderContainer(
          overrides: [
            placeServerProvider.overrideWithValue(server),
            recentWordsRepositoryProvider.overrideWithValue(memory),
          ],
        );
        screen = app.listen(placeSearchProvider, (_, _) {});
        notifier = app.read(placeSearchProvider.notifier);
        body(time);
        app.dispose();
        time.flushTimers();
      });
    });
  }

  run('이어서 적으면 멈춘 뒤에 마지막 말로 한 번만 묻는다', (time) {
    for (final text in ['t', 'tr', 'tree']) {
      notifier.type(text);
      time.elapse(PlaceSearchNotifier.pause ~/ 2);
    }
    expect(server.asked, isEmpty);
    expect(screen.read(), const Searching());
    time.elapse(PlaceSearchNotifier.pause);
    expect(server.asked, ['tree']);
    server.answer(0, const Ok([tree]));
    time.flushMicrotasks();
    expect(screen.read(), const Found('tree', [tree]));
  });

  run('늦게 온 앞의 답은 새 답을 덮지 않는다', (time) {
    notifier.type('tree');
    time.elapse(PlaceSearchNotifier.pause);
    notifier.type('park');
    time.elapse(PlaceSearchNotifier.pause);
    server.answer(1, const Ok([park]));
    time.flushMicrotasks();
    server.answer(0, const Failed(Failure.timedOut));
    time.flushMicrotasks();
    expect(screen.read(), const Found('park', [park]));
  });

  run('앞뒤 빈칸만 바뀌면 다시 묻지 않는다', (time) {
    notifier.searchNow('tree');
    time.elapse(Duration.zero);
    server.answer(0, const Ok([]));
    time.flushMicrotasks();
    notifier.type(' tree ');
    time.elapse(PlaceSearchNotifier.pause);
    expect(server.asked, ['tree']);
    expect(screen.read(), const Found('tree', []));
  });

  run('다시 찾는 동안 앞 결과를 두고, 지우면 기다리던 답도 버린다', (time) {
    notifier.searchNow('tree');
    time.elapse(Duration.zero);
    server.answer(0, const Ok([tree]));
    time.flushMicrotasks();
    notifier.type('park');
    expect(screen.read(), const Searching(shown: Found('tree', [tree])));
    time.elapse(PlaceSearchNotifier.pause);
    notifier.type('  ');
    server.answer(1, const Ok([park]));
    time.elapse(PlaceSearchNotifier.pause);
    expect(screen.read(), const NoWord());
  });

  run('실패하면 같은 말로 바로 다시 찾고, 찾는 중에는 겹쳐 묻지 않는다', (time) {
    notifier.type('tree');
    time.elapse(PlaceSearchNotifier.pause);
    server.answer(0, const Failed(Failure.unreachable));
    time.flushMicrotasks();
    expect(screen.read(), const SearchFailed());
    notifier
      ..retry()
      ..retry();
    time.elapse(Duration.zero);
    expect(server.asked, ['tree', 'tree']);
  });

  run('찾아서 고르면 그 곳과 찾은 말이 남는다', (time) {
    notifier.searchNow('tree');
    time.elapse(Duration.zero);
    server.answer(0, const Ok([tree]));
    time.flushMicrotasks();
    notifier.choose(tree);
    time.flushMicrotasks();
    expect(app.read(chosenPlaceProvider), tree);
    expect(memory.saved, const RecentWords(['tree', 'a']));
  });

  run('찾지 않고 가까운 곳을 고르면 찾은 말은 그대로다', (time) {
    notifier.choose(park);
    time.flushMicrotasks();
    expect(app.read(chosenPlaceProvider), park);
    expect(memory.saved, const RecentWords(['a']));
  });

  run('화면을 닫으면 묻지 않고, 늦게 온 답도 오류를 내지 않는다', (time) {
    notifier.searchNow('tree');
    time.elapse(Duration.zero);
    notifier.type('park');
    screen.close();
    time.elapse(PlaceSearchNotifier.pause * 2);
    server.answer(0, const Ok([tree]));
    time.flushMicrotasks();
    expect(server.asked, ['tree']);
  });

  run('저장한 말을 다 읽기 전에 더해도 앞의 것을 잃지 않는다', (time) {
    final recents = app.read(recentWordsProvider.notifier);
    unawaited(recents.add('b'));
    unawaited(recents.add('c'));
    time.flushMicrotasks();
    expect(memory.saved, const RecentWords(['c', 'b', 'a']));
    unawaited(recents.remove('b'));
    time.flushMicrotasks();
    expect(memory.saved, const RecentWords(['c', 'a']));
    unawaited(recents.clear());
    time.flushMicrotasks();
    expect(memory.saved, const RecentWords());
  });
}
