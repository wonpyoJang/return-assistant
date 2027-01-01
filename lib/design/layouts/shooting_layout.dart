import 'package:flutter/material.dart';

import '../components/buttons.dart';
import '../components/large_text.dart';
import '../components/reading_width.dart';
import '../components/shutter.dart';
import '../components/small_badge.dart';
import '../components/word_text.dart';
import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import '../tokens/window.dart';

/// 카메라로 찍는 화면의 틀. 글자가 카메라 그림을 덮지 않게 2배까지만 키운다.
/// 넓은 창에서는 기기를 쥔 엄지가 닿게, 낮은 창에서는 카메라 그림을 가리지
/// 않게 셔터를 오른쪽 가장자리에 둔다.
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

  static const _side = 120.0;
  static const _shortSide = 96.0;
  static const _shutterHeight = 0.6;

  /// 넓은 창에서 카메라 그림을 뺀 둘레의 크기.
  static EdgeInsets wideMargin(BuildContext context) => EdgeInsets.only(
    top: Extent.touch + Space.s8,
    right: _side,
    bottom: isLargeText(context) ? 140 : 88,
  );

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 2,
    child: LayoutBuilder(
      builder: (context, box) {
        final wide = isWideWindow(context);
        final short = !wide && isShortWindow(context);
        final beside = wide || short;
        final margin = switch ((wide, short)) {
          (true, _) => wideMargin(context),
          (_, true) => const EdgeInsets.only(right: _shortSide),
          _ => EdgeInsets.zero,
        };
        final shutter = Shutter(label: shootLabel, onPressed: onShoot);
        // 접거나 펼 때 카메라 그림이 새로 만들어지지 않게, 어느 배치에서나
        // viewfinder의 자리를 똑같이 둔다.
        return Stack(
          children: [
            Column(
              children: [
                SizedBox(
                  height: short ? Space.s8 : null,
                  child: short
                      ? null
                      : _Bar(
                          title: title,
                          backLabel: backLabel,
                          onBack: onBack,
                        ),
                ),
                SizedBox(height: short ? 0 : Space.s8),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: short ? Space.s8 : 0,
                      right: margin.right,
                    ),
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
                                padding: EdgeInsets.all(
                                  short ? Space.s12 : Space.s20,
                                ),
                                child: SmallBadge(
                                  timeLeft,
                                  look: BadgeLook.time,
                                ),
                              ),
                            ),
                          if (!beside)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  bottom: Space.s32,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    if (sides case (final left, _)) _Side(left),
                                    shutter,
                                    if (sides case (_, final right))
                                      _Side(right),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  height: short ? Space.s8 : (wide ? margin.bottom : null),
                  width: double.infinity,
                  padding: EdgeInsets.only(right: margin.right),
                  constraints: beside
                      ? null
                      : BoxConstraints(maxHeight: box.maxHeight / 4),
                  // 낮아서 보일 자리가 없어도 화면 읽기에는 남긴다.
                  child: short
                      ? Semantics(label: tip, child: const SizedBox.expand())
                      : _Tip(tip, badge: tipBadge, wide: wide),
                ),
              ],
            ),
            if (short)
              Positioned(
                top: Space.s8,
                right: (margin.right - Extent.touch) / 2,
                child: _Back(label: backLabel, onPressed: onBack),
              ),
            if (beside)
              Positioned(
                right: (margin.right - Extent.shutter) / 2,
                top: box.maxHeight * _shutterHeight - Extent.shutter / 2,
                child: shutter,
              ),
          ],
        );
      },
    ),
  );
}

class _Tip extends StatelessWidget {
  const _Tip(this.text, {required this.badge, required this.wide});
  final String text;
  final String? badge;
  final bool wide;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: wide
        ? const EdgeInsets.all(Space.s16)
        : const EdgeInsets.fromLTRB(Space.s16, Space.s20, Space.s16, Space.s32),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: Space.s16,
      children: [
        if (badge case final badge? when !isLargeText(context))
          SmallBadge(badge, look: BadgeLook.tip),
        Flexible(
          fit: wide ? FlexFit.loose : FlexFit.tight,
          child: WordText(
            text,
            textAlign: badge == null ? TextAlign.center : null,
            style: DesignText.bodySm.copyWith(color: DesignColors.onCamera),
          ),
        ),
      ],
    ),
  );
}

class _Back extends StatelessWidget {
  const _Back({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    color: DesignColors.onCamera,
    onPressed: onPressed,
    icon: Icon(
      Icons.arrow_back_ios_new,
      size: growingIcon(context, Extent.iconSm),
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
      _Back(label: backLabel, onPressed: onBack),
      Expanded(
        child: WordText(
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

  static const _gutter = Space.s12;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: DesignColors.camera,
    child: Center(
      child: ReadingWidth(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s24 - _gutter,
            vertical: Space.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 글이 길어도 다음으로 갈 버튼은 늘 보이게 글만 민다.
              Flexible(
                child: LargeTextScroll(
                  gutter: _gutter,
                  bar: DesignColors.onCamera,
                  child: SizedBox(
                    width: double.infinity,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WordText(
                          title,
                          style: DesignText.titleXl.copyWith(
                            color: DesignColors.onCamera,
                          ),
                          textScaler: titleScaler(context),
                        ),
                        const SizedBox(height: Space.s12),
                        WordText(
                          body,
                          style: DesignText.body.copyWith(
                            color: DesignColors.onCamera,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: Space.s24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: _gutter),
                child: MainButton(
                  button,
                  on: ButtonGround.camera,
                  onPressed: onPressed,
                ),
              ),
              if (secondary case final secondary?) ...[
                if (isLargeText(context)) const SizedBox(height: Space.s12),
                QuietButton(
                  secondary,
                  on: ButtonGround.camera,
                  onPressed: onSecondary,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
