import 'package:riverpod/riverpod.dart';

/// 방금 끝난 반납의 번호. 저장에 실패했을 때 지난 기록을 이번 것으로 보이지
/// 않으려고 가장 새 기록 대신 번호로 찾는다.
final latestParkingProvider = NotifierProvider<LatestParkingNotifier, String?>(
  LatestParkingNotifier.new,
);

class LatestParkingNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String returnId) => state = returnId;
}
