import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/bike_check/domain/value_object/bike_number.dart';
import '../features/bike_check/ui/bike_check_view.dart';
import '../features/bike_check/ui/scan_guide_view.dart';
import '../features/place_search/application/state/chosen_place_notifier.dart';
import '../features/return/application/state/late_notice_notifier.dart';
import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/state/return_state.dart';
import '../features/return/ui/answer/notice_banner.dart';
import 'fake_ride.dart';
import 'landing.dart';
import 'router.dart';

/// 링크나 푸시로 연 자전거를 확인하고, 이용자가 누르면 새 주행을 시작한다.
class BikePage extends ConsumerWidget {
  const BikePage(this.landing, {super.key});
  final BikeLanding landing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 앱이 꺼진 사이 끝내지 못한 반납은 화면이 뜬 뒤에야 읽힌다.
    ref.listen(returnProvider, (_, state) {
      if (state is! Riding && state is! Returned) {
        goToRide(GoRouter.of(context));
      }
    });
    return _WithLateNotice(
      child: BikeCheckView(
        number: BikeNumber.tryParse(landing.number),
        onClose: () => context.go(AppPaths.scan),
        onRide: () {
          ref.read(fakeRideProvider).newRide(startedAt: clock.now());
          ref.read(lateNoticeProvider.notifier).clear();
          ref.read(chosenPlaceProvider.notifier).clear();
          ref.invalidate(returnProvider);
          goToRide(GoRouter.of(context));
        },
      ),
    );
  }
}

/// 타는 자전거가 없을 때 보인다.
class ScanPage extends StatelessWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const _WithLateNotice(child: ScanGuideView());
}

/// 앞 반납의 늦은 답은 다음 자전거를 고르는 동안에도 온다.
class _WithLateNotice extends ConsumerStatefulWidget {
  const _WithLateNotice({required this.child});
  final Widget child;

  @override
  ConsumerState<_WithLateNotice> createState() => _WithLateNoticeState();
}

class _WithLateNoticeState extends ConsumerState<_WithLateNotice> {
  /// 반납 완료 화면에서 이미 보인 문제는 다시 띄우지 않는다.
  late final _seen = ref.read(lateNoticeProvider);

  @override
  Widget build(BuildContext context) {
    final issue = ref.watch(lateNoticeProvider);
    return AnnotatedRegion(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: NoticeOverlay(
          issue: issue == _seen ? null : issue,
          builder: (_) => widget.child,
        ),
      ),
    );
  }
}
