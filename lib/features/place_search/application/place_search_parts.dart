import 'package:riverpod/riverpod.dart';

import '../domain/interface/port/place_server.dart';
import '../domain/interface/repository/recent_words_repository.dart';

/// 반납할 곳 찾기가 쓰는 의존성. 진짜와 가짜 가운데 무엇을 쓸지는 `lib/app/`이
/// 정한다.
final placeServerProvider = Provider<PlaceServer>(
  (_) => throw StateError('placeServerProvider에 부품을 넣어야 한다'),
);

final recentWordsRepositoryProvider = Provider<RecentWordsRepository>(
  (_) => throw StateError('recentWordsRepositoryProvider에 부품을 넣어야 한다'),
);
