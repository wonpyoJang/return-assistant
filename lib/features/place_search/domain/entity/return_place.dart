import 'package:equatable/equatable.dart';

/// 자전거를 세우고 반납할 수 있는 곳.
class ReturnPlace extends Equatable {
  const ReturnPlace(
    this.id, {
    required this.name,
    required this.detail,
    required this.meters,
  });

  final String id;
  final String name;

  /// 이름만으로 찾기 어려울 때 보는 주소나 가까운 건물.
  final String detail;

  /// 찾을 때 있던 곳에서의 거리.
  final int meters;

  @override
  List<Object?> get props => [id, name, detail, meters];
}
