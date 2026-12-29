import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';
import '../../../../design/tokens/shape.dart';
import '../../../../design/tokens/motion.dart';

/// 원본의 「주행 중 화면으로 돌아갑니다」 팝업과 같은 모양.
class Popup extends StatelessWidget {
  const Popup({
    required this.picture,
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
    this.secondary,
    this.onSecondary,
    this.aboutParking = false,
    super.key,
  });

  final Widget picture;
  final String title;
  final String body;
  final String button;
  final VoidCallback onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;

  /// AI가 본 문제는 늦은 알림과 같은 노란색으로 말한다.
  final bool aboutParking;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final (ground, ink, quiet, pictureColor) = aboutParking
        ? (
            NoticeColors.ground,
            NoticeColors.ink,
            NoticeColors.ink,
            NoticeColors.ink,
          )
        : (
            colors.surface,
            colors.onSurface,
            colors.onSurfaceVariant,
            HostColors.bolt,
          );
    return ColoredBox(
      color: CameraColors.popupScrim,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: _FadeIn(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 14),
              decoration: BoxDecoration(
                color: ground,
                borderRadius: BorderRadius.circular(Corner.md),
              ),
              child: Column(
                children: [
                  IconTheme(
                    data: IconThemeData(size: 52, color: pictureColor),
                    child: picture,
                  ),
                  const SizedBox(height: 20),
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
                          const SizedBox(height: 10),
                          Text(
                            body,
                            textAlign: TextAlign.center,
                            style: texts.bodyMedium?.copyWith(color: quiet),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  FilledButton(
                    style: aboutParking ? noticeButton : null,
                    onPressed: onPressed,
                    child: Text(button, textAlign: TextAlign.center),
                  ),
                  if (secondary case final secondary?)
                    TextButton(
                      style: aboutParking
                          ? TextButton.styleFrom(foregroundColor: ink)
                          : null,
                      onPressed: onSecondary,
                      child: Text(secondary, textAlign: TextAlign.center),
                    ),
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
