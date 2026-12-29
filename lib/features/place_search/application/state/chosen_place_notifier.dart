import 'package:riverpod/riverpod.dart';

import '../../domain/entity/return_place.dart';

/// 이번 주행에서 반납하려고 고른 곳. 새로 타면 `lib/app/`이 비운다.
final chosenPlaceProvider = NotifierProvider<ChosenPlaceNotifier, ReturnPlace?>(
  ChosenPlaceNotifier.new,
);

class ChosenPlaceNotifier extends Notifier<ReturnPlace?> {
  @override
  ReturnPlace? build() => null;

  void choose(ReturnPlace place) => state = place;

  void clear() => state = null;
}
