import 'package:flutter/material.dart';

import '../design/tokens/colors.dart';
import '../design/tokens/type.dart';
import 'screen_slide.dart';

/// [strong]이면 휴대폰의 「대비 증가」에 맞춰 글자와 선을 더 뚜렷하게 한다.
ThemeData appTheme(Brightness brightness, {bool strong = false}) {
  final ink = DesignColors.ink.on(brightness);
  final colors =
      ColorScheme.fromSeed(
        seedColor: DesignColors.ink.light,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: ink,
        onPrimary: DesignColors.onInk.on(brightness),
        surface: DesignColors.surface.on(brightness),
        onSurface: DesignColors.onSurface.on(brightness),
        onSurfaceVariant: DesignColors.onSurfaceQuiet.on(
          brightness,
          strong: strong,
        ),
        surfaceContainerLow: DesignColors.surfaceLow.on(brightness),
        surfaceContainerHigh: DesignColors.surfaceHigh.on(brightness),
        inverseSurface: DesignColors.onSurface.on(brightness),
        outlineVariant: DesignColors.line.on(brightness, strong: strong),
        tertiary: DesignColors.info.on(brightness, strong: strong),
        tertiaryContainer: DesignColors.infoGround.on(brightness),
        onTertiaryContainer: DesignColors.onInfoGround.on(
          brightness,
          strong: strong,
        ),
      );
  return ThemeData(
    colorScheme: colors,
    fontFamily: designFont,
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colors.primary,
      strokeWidth: 3,
      strokeCap: StrokeCap.round,
      constraints: BoxConstraints.tight(const Size.square(24)),
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: const SlidePageTransitions(),
      },
    ),
    textTheme: TextTheme(
      headlineMedium: DesignText.titleXl,
      headlineSmall: DesignText.titleLg,
      titleLarge: DesignText.titleMd,
      titleMedium: DesignText.titleSm,
      bodyLarge: DesignText.body,
      bodyMedium: DesignText.bodySm,
      labelLarge: DesignText.label,
      bodySmall: DesignText.caption,
    ),
  );
}
