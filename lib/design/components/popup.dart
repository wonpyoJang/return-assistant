import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/motion.dart';
import '../tokens/shape.dart';
import 'buttons.dart';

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
    super.key,
  });

  final Widget picture;
  final String title;
  final String body;
  final String button;
  final VoidCallback onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  /// 이용자가 고칠 문제면 `Notice`와 같은 노란색으로 말한다.
  final bool warns;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final on = warns ? ButtonGround.warning : ButtonGround.surface;
    final (ground, ink, quiet) = warns
        ? (DesignColors.warning, DesignColors.onWarning, DesignColors.onWarning)
        : (colors.surface, colors.onSurface, colors.onSurfaceVariant);
    return ColoredBox(
      color: DesignColors.scrim,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s24,
            vertical: Space.s16,
          ),
          child: _FadeIn(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                Space.s16,
                Space.s32,
                Space.s16,
                Space.s16,
              ),
              decoration: BoxDecoration(
                color: ground,
                borderRadius: BorderRadius.circular(Corner.md),
              ),
              child: Column(
                children: [
                  IconTheme(
                    data: IconThemeData(size: 52, color: ink),
                    child: picture,
                  ),
                  const SizedBox(height: Space.s20),
                  MergeSemantics(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        children: [
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: texts.titleLarge?.copyWith(color: ink),
                            // iOS처럼 이미 큰 제목은 본문보다 덜 키운다.
                            textScaler: MediaQuery.textScalerOf(
                              context,
                            ).clamp(maxScaleFactor: 2),
                          ),
                          const SizedBox(height: Space.s8),
                          Text(
                            body,
                            textAlign: TextAlign.center,
                            style: texts.bodyMedium?.copyWith(color: quiet),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.s24),
                  MainButton(button, on: on, onPressed: onPressed),
                  if (secondary case final secondary?)
                    QuietButton(secondary, on: on, onPressed: onSecondary),
                ],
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
