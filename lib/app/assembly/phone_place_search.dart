import 'package:flutter_riverpod/misc.dart';

import '../../core/prefs_client.dart';
import '../../features/place_search/application/place_search_parts.dart';
import '../../features/place_search/infrastructure/device/device_recent_words.dart';
import '../../features/place_search/infrastructure/device/recent_words_client.dart';
import '../../features/place_search/infrastructure/fake/fake_place_server.dart';
import '../fake_ride.dart';

/// 휴대폰 앱의 반납할 곳 찾기. 장소는 가짜, 최근에 찾은 말은 진짜로 남긴다.
final phonePlaceSearch = <Override>[
  placeServerProvider.overrideWith(
    (ref) => FakePlaceServer(isOffline: ref.watch(isOfflineProvider)),
  ),
  recentWordsRepositoryProvider.overrideWith(
    (ref) =>
        DeviceRecentWords(RecentWordsClient(ref.watch(prefsClientProvider))),
  ),
];
