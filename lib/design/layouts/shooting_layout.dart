import 'package:flutter/material.dart';

import '../components/buttons.dart';
import '../components/shutter.dart';
import '../components/small_badge.dart';
import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';

/// 카메라로 찍는 화면의 틀. 글자가 카메라 그림을 덮지 않게 2배까지만 키운다.
class ShootingLayout extends StatelessWidget {
  const ShootingLayout({
    required this.title,
    required this.backLabel,
    required this.onBack,
    required this.viewfinder,
    required this.shootLabel,
    required this.onShoot,
    required this.tip,
    this.tipBadge,
    this.timeLeft,
    this.sides,
    super.key,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;
  final Widget viewfinder;
  final String shootLabel;
  final VoidCallback? onShoot;
  final String tip;
  final String? tipBadge;
  final String? timeLeft;

  /// 셔터 양옆의 그림. 모양만 있어 누를 수 없고 화면 읽기도 읽지 않는다.
  final (IconData, IconData)? sides;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 2,
    child: LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          _Bar(title: title, backLabel: backLabel, onBack: onBack),
          const SizedBox(height: Space.s8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(Corner.lg),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  viewfinder,
                  if (timeLeft case final timeLeft?)
                    Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.all(Space.s20),
                        child: SmallBadge(timeLeft, look: BadgeLook.time),
                      ),
                    ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: Space.s32),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          if (sides case (final left, _)) _Side(left),
                          Shutter(label: shootLabel, onPressed: onShoot),
                          if (sides case (_, final right)) _Side(right),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight / 4),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                Space.s16,
                Space.s20,
                Space.s16,
                Space.s32,
              ),
              child: Row(
                spacing: Space.s16,
                children: [
                  if (tipBadge case final badge?)
                    SmallBadge(badge, look: BadgeLook.tip),
                  Expanded(
                    child: Text(
                      tip,
                      textAlign: tipBadge == null ? TextAlign.center : null,
                      style: DesignText.bodySm.copyWith(
                        color: DesignColors.onCamera,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.title,
    required this.backLabel,
    required this.onBack,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: backLabel,
        color: DesignColors.onCamera,
        onPressed: onBack,
        icon: const Icon(Icons.arrow_back_ios_new, size: Extent.iconSm),
      ),
      Expanded(
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: DesignText.titleSm.copyWith(color: DesignColors.onCamera),
        ),
      ),
      const SizedBox(width: Extent.touch),
    ],
  );
}

class _Side extends StatelessWidget {
  const _Side(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: DesignColors.cameraSide,
        border: Border.all(color: DesignColors.onCamera),
      ),
      child: Icon(icon, size: 22, color: DesignColors.onCamera),
    ),
  );
}

/// 카메라를 켜지 못한 화면. 카메라 없이도 다음으로 갈 버튼을 늘 준다.
class NoCameraLayout extends StatelessWidget {
  const NoCameraLayout({
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
    this.secondary,
    this.onSecondary,
    super.key,
  });

  final String title;
  final String body;
  final String button;
  final VoidCallback onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: DesignColors.camera,
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(Space.s24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: DesignText.titleXl.copyWith(color: DesignColors.onCamera),
            ),
            const SizedBox(height: Space.s12),
            Text(
              body,
              style: DesignText.body.copyWith(color: DesignColors.onCamera),
            ),
            const SizedBox(height: Space.s24),
            MainButton(button, on: ButtonGround.camera, onPressed: onPressed),
            if (secondary case final secondary?)
              Center(
                child: QuietButton(
                  secondary,
                  on: ButtonGround.camera,
                  onPressed: onSecondary,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
