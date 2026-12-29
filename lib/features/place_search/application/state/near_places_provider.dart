import 'package:return_assistant/core/connection/connection.dart';
import 'package:return_assistant/core/result.dart';
import 'package:riverpod/riverpod.dart';

import '../../domain/entity/return_place.dart';
import '../place_search_parts.dart';

const nearPlacesLimit = 3;

/// 달리는 동안 가까운 곳이 바뀌므로 찾기를 열 때마다 새로 묻는다.
final nearPlacesProvider =
    FutureProvider.autoDispose<Result<List<ReturnPlace>, Failure>>(
      (ref) => ref.askUntilAnswered(
        () => ref.watch(placeServerProvider).near(limit: nearPlacesLimit),
      ),
    );
