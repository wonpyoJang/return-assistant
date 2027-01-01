import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/motion.dart';
import '../tokens/shape.dart';
import '../tokens/window.dart';
import 'buttons.dart';
import 'large_text.dart';
import 'word_text.dart';

/// 하던 일을 멈추고 하나를 고르게 하는 안내 창.
class Popup extends StatelessWidget {
  const Popup({
    required this.picture,
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
    this.secondary,
    this.onSecondary,
    this.warns = false,
    this.dims = true,
    super.key,
  });

  final Widget picture;
  final String title;

  /// 이어 읽으면 뜻이 달라지지 않게 문장마다 따로 받는다.
  final List<String> body;
  final String button;
  final VoidCallback onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  /// 이용자가 고칠 문제면 `Notice`와 같은 노란색으로 말한다.
  final bool warns;

  /// 뒤를 어둡게 한다. 창을 띄우는 쪽이 이미 어둡게 했으면 끈다.
  final bool dims;

  static const _gutter = Space.s12;
  static const _widest = 400.0;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final on = warns ? ButtonGround.warning : ButtonGround.surface;
    final (ground, ink, quiet) = warns
        ? (DesignColors.warning, DesignColors.onWarning, DesignColors.onWarning)
        : (colors.surface, colors.onSurface, colors.onSurfaceVariant);
    final large = isLargeText(context);
    final tight = large || isShortWindow(context) || isHalfFoldedFlat(context);
    return ColoredBox(
      color: dims ? DesignColors.scrim : Colors.transparent,
      // 접힌 선에 글과 버튼이 걸리지 않게 아래나 오른쪽 칸에 둔다.
      child: DisplayFeatureSubScreen(
        anchorPoint: const Offset(double.maxFinite, double.maxFinite),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s24,
              vertical: Space.s16,
            ),
            child: _FadeIn(
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: _widest),
                // 스크롤 막대가 글과 겹치지 않게 여백의 일부를 안쪽에서 준다.
                padding: EdgeInsets.fromLTRB(
                  Space.s16 - _gutter,
                  tight ? Space.s16 : Space.s32,
                  Space.s16 - _gutter,
                  Space.s16,
                ),
                decoration: BoxDecoration(
                  color: ground,
                  borderRadius: BorderRadius.circular(Corner.md),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 글이 길어도 할 일은 늘 보이게 글만 민다.
                    Flexible(
                      child: LargeTextScroll(
                        gutter: _gutter,
                        bar: warns ? ink : null,
                        child: Column(
                          children: [
                            // 큰 글자와 낮은 창에서는 그림보다 글에 자리를 준다.
                            if (!tight) ...[
                              IconTheme(
                                data: IconThemeData(size: 52, color: ink),
                                child: picture,
                              ),
                              const SizedBox(height: Space.s20),
                            ],
                            MergeSemantics(
                              child: Semantics(
                                liveRegion: true,
                                child: Column(
                                  children: [
                                    WordText(
                                      title,
                                      textAlign: TextAlign.center,
                                      style: texts.titleLarge?.copyWith(
                                        color: ink,
                                      ),
                                      textScaler: titleScaler(context),
                                    ),
                                    const SizedBox(height: Space.s8),
                                    Column(
                                      spacing: large ? Space.s12 : 0,
                                      children: [
                                        for (final sentence in body)
                                          WordText(
                                            sentence,
                                            textAlign: TextAlign.center,
                                            style: texts.bodyMedium?.copyWith(
                                              color: quiet,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: large ? Space.s12 : Space.s24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _gutter),
                      child: MainButton(button, on: on, onPressed: onPressed),
                    ),
                    if (secondary case final secondary?) ...[
                      if (large) const SizedBox(height: Space.s12),
                      QuietButton(secondary, on: on, onPressed: onSecondary),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 바탕은 바로 어두워지고 창만 나타난다. 버튼은 처음부터 누를 수 있다.
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Motion.fade,
    curve: Curves.easeOut,
    builder: (_, shown, child) =>
        Opacity(opacity: shown, alwaysIncludeSemantics: true, child: child),
    child: child,
  );
}
