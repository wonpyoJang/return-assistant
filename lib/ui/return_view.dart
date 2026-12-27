import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/demo_world.dart';
import '../domain/parking_judge.dart';
import '../return_cubit.dart';
import '../return_state.dart';
import 'street_scene.dart';

class ReturnView extends StatelessWidget {
  const ReturnView({required this.judge, required this.server, super.key});

  final DemoJudge judge;
  final DemoServer server;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ReturnCubit>();
    return BlocBuilder<ReturnCubit, ReturnState>(
      builder: (context, state) => switch (state) {
        Riding(:final timedOut) => _Riding(
          startedAt: server.rideStartedAt,
          timedOut: timedOut,
          onReturn: cubit.pressReturn,
        ),
        ReadingGuide() => _Message(
          icon: Icons.photo_camera_outlined,
          title: '자전거와 주변이\n모두 보이게 찍어 주세요',
          body: '요금은 멈춰 두었어요.\n촬영 시간은 이 안내를 닫은 뒤부터 셉니다.',
          button: '촬영하기',
          onPressed: cubit.closeGuide,
        ),
        Shooting(:final secondsLeft) => _Camera(
          scene: judge.scene,
          secondsLeft: secondsLeft,
          onShoot: () => cubit.takePhoto(
            ParkingPhoto('photo-${clock.now().millisecondsSinceEpoch}'),
          ),
        ),
        Judging() => const _Message(
          busy: true,
          title: '잘 세웠는지 보고 있어요',
          body: '4초 안에 답이 없으면\n기다리지 않고 바로 반납해요.',
        ),
        NeedsMove(:final issue, :final canSkip) => _Message(
          icon: Icons.warning_amber_rounded,
          title: issue.title,
          body: '${issue.guide}.\n옮기는 동안 요금은 멈춰 있어요.',
          button: '옮겼어요, 다시 찍기',
          onPressed: cubit.retake,
          secondary: canSkip ? '그대로 반납하기' : null,
          onSecondary: cubit.skipMove,
        ),
        Sending(:final failures) when failures > 0 => _Message(
          icon: Icons.cloud_off_outlined,
          title: '통신이 끊겨\n반납을 아직 못 보냈어요',
          body:
              '요금은 반납을 누른 시각까지만 계산해요.\n'
              '통신이 돌아오면 저절로 보냅니다.',
          button: '지금 다시 보내기',
          onPressed: cubit.sendNow,
        ),
        Sending() => const _Message(busy: true, title: '반납하고 있어요'),
        Returned(:final receipt, :final review) => _Message(
          icon: Icons.check_circle_outline,
          title: '반납했어요',
          body:
              '${receipt.minutes}분 이용 · ${won(receipt.fare)}'
              '${review == null ? '' : '\n\n운영팀 확인 목록에 추가됨\n'
                        '(${review.label})'}',
        ),
      },
    );
  }
}

String won(int amount) {
  final digits = '$amount'.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => ',',
  );
  return '$digits원';
}

class _Riding extends StatefulWidget {
  const _Riding({
    required this.startedAt,
    required this.timedOut,
    required this.onReturn,
  });

  final DateTime startedAt;
  final bool timedOut;
  final VoidCallback onReturn;

  @override
  State<_Riding> createState() => _RidingState();
}

class _RidingState extends State<_Riding> {
  late final Timer _tick = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = clock.now().difference(widget.startedAt).inSeconds;
    final minutes = (seconds / 60).ceil();
    final fare = DemoServer.unlockFare + DemoServer.farePerMinute * minutes;
    return _Message(
      icon: Icons.pedal_bike,
      title: '$minutes분 이용 중',
      body:
          '예상 요금 ${won(fare)}'
          '${widget.timedOut ? '\n\n촬영 시간이 지나 주행으로 돌아왔어요.\n'
                    '다시 반납을 누르면 바로 촬영합니다.' : ''}',
      button: '반납하기',
      onPressed: widget.onReturn,
    );
  }
}

class _Camera extends StatelessWidget {
  const _Camera({
    required this.scene,
    required this.secondsLeft,
    required this.onShoot,
  });

  final Scene scene;
  final int secondsLeft;
  final VoidCallback onShoot;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        StreetScene(scene),
        Align(
          alignment: Alignment.topCenter,
          child: Container(
            margin: const EdgeInsets.only(top: 40),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xE61B211F),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              '$secondsLeft초 남음 · 요금 멈춤',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 36),
            child: IconButton.filled(
              tooltip: '사진 찍기',
              iconSize: 36,
              padding: const EdgeInsets.all(18),
              onPressed: onShoot,
              icon: const Icon(Icons.photo_camera),
            ),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    this.body,
    this.icon,
    this.busy = false,
    this.button,
    this.onPressed,
    this.secondary,
    this.onSecondary,
  });

  final String title;
  final String? body;
  final IconData? icon;
  final bool busy;
  final String? button;
  final VoidCallback? onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          if (busy)
            const SizedBox.square(
              dimension: 48,
              child: CircularProgressIndicator(),
            )
          else
            Icon(icon, size: 56, color: primary),
          const SizedBox(height: 24),
          Text(
            title,
            style: const TextStyle(
              fontSize: 26,
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (body case final body?)
            Text(body, style: const TextStyle(fontSize: 16, height: 1.5)),
          const Spacer(flex: 2),
          if (button case final button?)
            FilledButton(onPressed: onPressed, child: Text(button)),
          if (secondary case final secondary?)
            Center(
              child: TextButton(onPressed: onSecondary, child: Text(secondary)),
            ),
        ],
      ),
    );
  }
}
