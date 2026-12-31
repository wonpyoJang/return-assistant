import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/features/parking_log/ui/parking_score_bar.dart';
import 'package:return_assistant/features/place_search/ui/place_bar.dart';
import 'package:return_assistant/features/return/application/state/late_notice_notifier.dart';
import 'package:return_assistant/features/return/application/state/return_notifier.dart';
import 'package:return_assistant/features/return/domain/entity/parking_photo.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/answer/notice_banner.dart';
import 'package:return_assistant/features/return/ui/camera/camera_frame.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

import 'router.dart';
import 'street_scene.dart';

/// 웹 데모의 주행과 반납 화면. 사진은 조작판이 고른 그림으로 대신한다.
class DemoRide extends ConsumerWidget {
  const DemoRide({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final world = context.dependOnInheritedWidgetOfExactType<DemoWorld>()!;
    return Scaffold(
      body: NoticeOverlay(
        issue: ref.watch(lateNoticeProvider),
        builder: (seenIssue) => ReturnView(
          startedAt: world.server.rideStartedAt,
          fareRule: FakeServer.fareRule,
          onReportFault: () => _reportFault(context, ref),
          placeBar: PlaceBar(onSearch: () => openPlaceSearch(context)),
          scoreBar: ({required waiting}) => ParkingScoreBar(
            waiting: waiting,
            onOpen: () => openParkings(context),
          ),
          onRideAgain: world.onNewRide,
          lateIssue: seenIssue,
          camera: (step) => CameraFrame(
            viewfinder: StreetScene(world.judge.scene),
            secondsLeft: step.secondsLeft,
            covered: step.covered,
            onShoot: () =>
                step.onPhoto(ParkingPhoto(ParkingPhoto.newId(clock.now()))),
            onCloseGuide: step.onCloseGuide,
            onCancel: step.onCancel,
          ),
        ),
      ),
    );
  }

  Future<void> _reportFault(BuildContext context, WidgetRef ref) async {
    final stopRiding = await openFaultReport(context);
    if (stopRiding && context.mounted) {
      await ref.read(returnProvider.notifier).pressReturn();
    }
  }
}

/// 조작판이 바꾸는 것을 주소표가 만든 화면까지 내려 준다.
class DemoWorld extends InheritedWidget {
  const DemoWorld({
    required this.judge,
    required this.server,
    required this.onNewRide,
    required super.child,
    super.key,
  });
  final FakeJudge judge;
  final FakeServer server;
  final VoidCallback onNewRide;

  /// 가짜 의존성은 같은 객체인 채 속만 바뀌므로 늘 다시 그린다.
  @override
  bool updateShouldNotify(DemoWorld old) => true;
}
