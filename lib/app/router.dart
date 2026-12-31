import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'landing.dart';
import 'launch.dart';
import 'return_first.dart';

/// 앱이 스스로 연 화면이라는 표시. 링크와 푸시로는 붙일 수 없다.
enum _From { app }

/// 신고 화면을 띄우고, 이용자가 주행을 끝내기로 하고 닫았는지 돌려준다.
/// 화면이 바뀌기 전에 한 번 더 눌려 이미 떠 있으면 또 띄우지 않는다.
Future<bool> openFaultReport(BuildContext context) async {
  final router = GoRouter.of(context);
  if (router.state.matchedLocation == AppPaths.faultReport) return false;
  final stopRiding = await router.push<bool>(
    AppPaths.faultReport,
    extra: _From.app,
  );
  return stopRiding ?? false;
}

/// 반납할 곳을 찾는 화면을 띄운다. 이미 떠 있으면 또 띄우지 않는다.
void openPlaceSearch(BuildContext context) {
  _openOnce(GoRouter.of(context), AppPaths.places);
}

/// 내 주차 점수와 기록을 띄운다. 이미 떠 있으면 또 띄우지 않는다.
void openParkings(BuildContext context) =>
    _openOnce(GoRouter.of(context), AppPaths.parkings);

void openParking(BuildContext context, String returnId) => _openOnce(
  GoRouter.of(context),
  '${AppPaths.parkings}/${Uri.encodeComponent(returnId)}',
);

void _openOnce(GoRouter router, String location) {
  if (router.state.uri.path == location) return;
  unawaited(router.push<void>(location, extra: _From.app));
}

/// 위에 뜬 화면을 모두 닫고 주행 화면으로 간다.
void goToRide(GoRouter router) => router.go(AppPaths.ride, extra: _From.app);

/// 앱의 라우트 테이블. 어느 화면을 꽂을지는 진입점이 정한다.
/// 한 번만 만든다. 다시 만들면 보던 화면을 잃는다.
/// [frame]이 있으면 모든 화면을 그 안에 그린다.
/// [launch]가 있으면 앱을 켠 링크는 하던 주행이 없는 것으로 본다.
GoRouter appRouter({
  required WidgetBuilder ride,
  required WidgetBuilder faultReport,
  required WidgetBuilder places,
  required WidgetBuilder parkings,
  required Widget Function(String returnId) parking,
  required WidgetBuilder scan,
  required Widget Function(BikeLanding landing) bike,
  Widget Function(Widget screen)? frame,
  Launch? launch,
}) {
  final phone = GlobalKey<NavigatorState>();
  final screens = [
    GoRoute(
      path: AppPaths.ride,
      builder: (context, _) => ride(context),
      routes: [
        GoRoute(
          path: AppPaths.faultReport.substring(AppPaths.ride.length + 1),
          builder: (context, _) => faultReport(context),
        ),
        GoRoute(
          path: AppPaths.places.substring(AppPaths.ride.length + 1),
          builder: (context, _) => places(context),
        ),
        GoRoute(
          path: AppPaths.parkings.substring(AppPaths.ride.length + 1),
          builder: (context, _) => parkings(context),
        ),
        GoRoute(
          path: '${AppPaths.parkings.substring(AppPaths.ride.length + 1)}/:id',
          builder: (_, state) => parking(state.pathParameters['id']!),
        ),
      ],
    ),
    GoRoute(path: AppPaths.scan, builder: (context, _) => scan(context)),
    GoRoute(
      path: '${AppPaths.bikes}/:number',
      builder: (_, state) => bike(BikeLanding(state.pathParameters['number']!)),
    ),
  ];
  return GoRouter(
    navigatorKey: frame == null ? phone : null,
    initialLocation: AppPaths.ride,
    routes: [
      if (frame == null)
        ...screens
      else
        ShellRoute(
          navigatorKey: phone,
          builder: (_, _, screen) => frame(screen),
          routes: screens,
        ),
    ],
    onEnter: (_, current, next, _) {
      // 앱을 켤 때는 아직 화면이 없어 막을 수 없다. `redirect`가 거른다.
      if (identical(current, next)) return const Allow();
      final landing = _landing(next);
      if (_isUnder(AppPaths.ride, current) &&
          next.extra != _From.app &&
          (landing == null || landing is RideLanding)) {
        // 주행 화면 위에서 쓰던 신고나 찾기를 닫지 않는다.
        return const Block.stop();
      }
      final screen = phone.currentContext;
      final leavesRide =
          _isUnder(AppPaths.ride, current) && !_isUnder(AppPaths.ride, next);
      if (screen == null ||
          !leavesRide ||
          mayLeaveRide(screen, opening: launch?.isOpening ?? false)) {
        return const Allow();
      }
      return Block.then(() => tellToReturnFirst(screen));
    },
    redirect: (_, state) => state.extra == _From.app || _landing(state) != null
        ? null
        : AppPaths.ride,
    // 모르는 주소로 들어와도 하던 반납을 이어 갈 수 있게 한다.
    onException: (_, _, router) => goToRide(router),
  );
}

Landing? _landing(GoRouterState state) => Landing.tryParse(state.uri);

bool _isUnder(String path, GoRouterState state) =>
    '${state.uri.path}/'.startsWith('$path/');
