import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

abstract final class AppPaths {
  /// 주행 중부터 반납 완료까지. 그 안의 단계는 `ReturnState`가 고른다.
  static const ride = '/ride';

  /// 주행 화면 위에 뜬다. 닫으면 하던 주행이 그대로 있다.
  static const faultReport = '$ride/report';
}

/// 신고 화면을 띄우고, 이용자가 주행을 끝내기로 하고 닫았는지 돌려준다.
Future<bool> openFaultReport(BuildContext context) async =>
    await context.push<bool>(AppPaths.faultReport) ?? false;

/// 앱의 주소표. 어느 화면을 꽂을지는 시작점이 정한다.
/// 한 번만 만든다. 다시 만들면 보던 화면을 잃는다.
/// [frame]이 있으면 모든 화면을 그 안에 그린다.
GoRouter appRouter({
  required WidgetBuilder ride,
  required WidgetBuilder faultReport,
  Widget Function(Widget screen)? frame,
}) {
  final screens = GoRoute(
    path: AppPaths.ride,
    builder: (context, _) => ride(context),
    routes: [
      GoRoute(
        path: AppPaths.faultReport.substring(AppPaths.ride.length + 1),
        builder: (context, _) => faultReport(context),
      ),
    ],
  );
  return GoRouter(
    initialLocation: AppPaths.ride,
    routes: [
      if (frame == null)
        screens
      else
        ShellRoute(builder: (_, _, screen) => frame(screen), routes: [screens]),
    ],
    // 모르는 주소로 들어와도 하던 반납을 이어 갈 수 있게 한다.
    onException: (_, _, router) => router.go(AppPaths.ride),
  );
}
