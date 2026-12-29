import 'package:equatable/equatable.dart';

/// 자전거에 적힌 번호. 링크에서 온 글자는 누구나 지어낼 수 있어, 모양이
/// 맞을 때만 만든다.
class BikeNumber extends Equatable {
  const BikeNumber._(this.text);

  static final _shape = RegExp(r'^[A-Z][0-9]{4}$');

  static BikeNumber? tryParse(String text) =>
      _shape.hasMatch(text) ? BikeNumber._(text) : null;

  final String text;

  @override
  List<Object?> get props => [text];
}
