import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/features/place_search/domain/entity/return_place.dart';
import 'package:return_assistant/features/place_search/domain/value_object/recent_words.dart';
import 'package:return_assistant/features/place_search/infrastructure/device/device_recent_words.dart';
import 'package:return_assistant/features/place_search/infrastructure/device/recent_words_client.dart';
import 'package:return_assistant/features/place_search/infrastructure/fake/fake_place_server.dart';

import 'memory_prefs.dart';

void main() {
  test('다시 찾은 말은 앞으로 오고, 다섯 개를 넘으면 오래된 것을 버린다', () {
    var recent = const RecentWords();
    for (final word in ['1', '2', '3', '4', '5', '2', '6']) {
      recent = recent.add(word);
    }
    expect(recent.words, ['6', '2', '5', '4', '3']);
  });

  group('휴대폰에', () {
    late MemoryPrefs prefs;
    late List<String> lines;
    late DeviceRecentWords repository;
    setUp(() {
      prefs = MemoryPrefs();
      lines = [];
      repository = DeviceRecentWords(
        RecentWordsClient(PrefsClient(prefs: prefs, log: lines.add)),
      );
    });

    test('남긴 말을 그대로 꺼내고, 모두 지우면 자리도 없앤다', () async {
      expect(await repository.load(), const RecentWords());
      await repository.save(const RecentWords(['강변', '공원']));
      expect(await repository.load(), const RecentWords(['강변', '공원']));
      await repository.save(const RecentWords());
      expect(prefs.text, isNull);
    });

    for (final text in ['{}', '{"words": "강변"}', '{"words": ["강변", 1]}']) {
      test('모양이 다른 $text은 없는 것으로 보고 내용 없이 로그만 남긴다', () async {
        prefs.text = text;
        expect(await repository.load(), const RecentWords());
        expect(lines.single, isNot(contains('강변')));
      });
    }

    test('저장소가 고장 나도 던지지 않는다', () async {
      prefs.broken = true;
      expect(await repository.load(), const RecentWords());
      await repository.save(const RecentWords(['강변']));
      expect(lines, hasLength(2));
    });
  });

  group('가짜 장소 서버는', () {
    List<int> meters(Result<List<ReturnPlace>, Failure> answer) => [
      for (final place in (answer as Ok<List<ReturnPlace>, Failure>).value)
        place.meters,
    ];

    test('가까운 곳부터 주고 띄어쓰기가 달라도 찾는다', () async {
      final server = FakePlaceServer();
      expect(meters(await server.near(limit: 3)), [240, 320, 410]);
      expect(meters(await server.search('은행 나무')), [240, 410, 650]);
      expect(meters(await server.search('달맞이고개')), isEmpty);
    });

    test('통신이 끊기면 실패를 돌려준다', () async {
      final server = FakePlaceServer(isOffline: () => true);
      final answer = await server.search('강변');
      expect(answer, isA<Failed<List<ReturnPlace>, Failure>>());
    });
  });
}
