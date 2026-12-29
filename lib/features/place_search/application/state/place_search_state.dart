import 'package:equatable/equatable.dart';

import '../../domain/entity/return_place.dart';

sealed class PlaceSearchState extends Equatable {
  const PlaceSearchState();

  /// 다시 찾는 동안에도 남겨 둘 결과.
  Found? get shown => null;

  @override
  List<Object?> get props => [];
}

/// 아직 아무것도 적지 않았다.
class NoWord extends PlaceSearchState {
  const NoWord();
}

/// 더 적기를 기다리거나 답을 기다린다.
class Searching extends PlaceSearchState {
  const Searching({this.shown});

  @override
  final Found? shown;

  @override
  List<Object?> get props => [shown];
}

class Found extends PlaceSearchState {
  const Found(this.word, this.places);
  final String word;
  final List<ReturnPlace> places;

  @override
  Found? get shown => places.isEmpty ? null : this;

  @override
  List<Object?> get props => [word, places];
}

class SearchFailed extends PlaceSearchState {
  const SearchFailed();
}
