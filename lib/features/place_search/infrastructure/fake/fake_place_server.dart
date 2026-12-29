import 'package:return_assistant/core/result.dart';

import '../../domain/entity/return_place.dart';
import '../../domain/interface/port/place_server.dart';
import 'fake_places.dart';

/// 반납할 곳의 자료가 없어 지어낸 곳에서 찾는다. 거리도 정해 둔 값이다.
class FakePlaceServer implements PlaceServer {
  FakePlaceServer({this.isOffline = _online});

  final bool Function() isOffline;

  @override
  Future<Result<List<ReturnPlace>, Failure>> near({required int limit}) =>
      _answer(() => fakePlaces.take(limit).toList());

  /// 띄어 쓰는 방법이 달라도 찾는다.
  @override
  Future<Result<List<ReturnPlace>, Failure>> search(String word) => _answer(
    () => [
      for (final place in fakePlaces)
        if (_flat('${place.name}${place.detail}').contains(_flat(word))) place,
    ],
  );

  Future<Result<List<ReturnPlace>, Failure>> _answer(
    List<ReturnPlace> Function() places,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    return isOffline() ? const Failed(Failure.unreachable) : Ok(places());
  }

  static String _flat(String text) => text.replaceAll(RegExp(r'\s'), '');

  static bool _online() => false;
}
