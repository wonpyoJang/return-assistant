import 'package:bloc/bloc.dart';

import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';

/// 반납을 끝낸 뒤에 온 답 가운데 앱에서 알릴 문제. 없으면 null이다.
/// 시스템 알림을 거절한 사람도 앱에서는 보게 [device]와 따로 알린다.
class LateNoticeCubit extends Cubit<ParkingIssue?> implements LateNotice {
  LateNoticeCubit({this.device = const NoNotice()}) : super(null);

  final LateNotice device;

  /// 새 사진을 보면 앞 반납의 알림은 이 반납의 것으로 읽히므로 치운다.
  @override
  void waitFor(String photoId) {
    clear();
    device.waitFor(photoId);
  }

  @override
  void prepare() => device.prepare();

  @override
  void finish(String photoId, {ParkingIssue? issue}) {
    if (issue != null) _show(issue);
    device.finish(photoId, issue: issue);
  }

  void clear() => _show(null);

  /// 답은 화면이 닫힌 뒤에도 온다.
  void _show(ParkingIssue? issue) {
    if (!isClosed) emit(issue);
  }
}
