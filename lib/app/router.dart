import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

abstract final class AppPaths {
  /// 주행 중부터 반납 완료까지. 그 안의 단계는 `ReturnState`가 고른다.
  static const ride = '/ride';
}

/// 앱의 주소표. 어느 화면을 꽂을지는 시작점이 정한다.
/// 한 번만 만든다. 다시 만들면 보던 화면을 잃는다.
GoRouter appRouter({required WidgetBuilder ride}) => GoRouter(
  initialLocation: AppPaths.ride,
  routes: [
    GoRoute(path: AppPaths.ride, builder: (context, _) => ride(context)),
  ],
  // 모르는 주소로 들어와도 하던 반납을 이어 갈 수 있게 한다.
  onException: (_, _, router) => router.go(AppPaths.ride),
);
