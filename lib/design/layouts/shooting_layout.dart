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
/// 넓은 창에서는 기기를 쥔 엄지가 닿게 셔터를 오른쪽 가장자리에 둔다.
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
        final margin = wideMargin(context);
        final shutter = Shutter(label: shootLabel, onPressed: onShoot);
        // 접거나 펼 때 카메라 그림이 새로 만들어지지 않게, 두 배치에서
        // viewfinder의 자리를 똑같이 둔다.
        return Stack(
          children: [
            Column(
              children: [
                _Bar(title: title, backLabel: backLabel, onBack: onBack),
                const SizedBox(height: Space.s8),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: wide ? margin.right : 0),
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
                                child: SmallBadge(
                                  timeLeft,
                                  look: BadgeLook.time,
                                ),
                              ),
                            ),
                          if (!wide)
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
                  height: wide ? margin.bottom : null,
                  padding: EdgeInsets.only(right: wide ? margin.right : 0),
                  constraints: wide
                      ? null
                      : BoxConstraints(maxHeight: box.maxHeight / 4),
                  child: SingleChildScrollView(
                    padding: wide
                        ? const EdgeInsets.all(Space.s16)
                        : const EdgeInsets.fromLTRB(
                            Space.s16,
                            Space.s20,
                            Space.s16,
                            Space.s32,
                          ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: Space.s16,
                      children: [
                        if (tipBadge case final badge?
                            when !isLargeText(context))
                          SmallBadge(badge, look: BadgeLook.tip),
                        Flexible(
                          fit: wide ? FlexFit.loose : FlexFit.tight,
                          child: WordText(
                            tip,
                            textAlign: tipBadge == null
                                ? TextAlign.center
                                : null,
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
            if (wide)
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
        icon: Icon(
          Icons.arrow_back_ios_new,
          size: growingIcon(context, Extent.iconSm),
        ),
      ),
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
