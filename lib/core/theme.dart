import 'package:flutter/material.dart';

import '../design/tokens/colors.dart';
import '../design/tokens/type.dart';
import 'screen_slide.dart';

ThemeData appTheme(Brightness brightness) {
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
        onSurfaceVariant: DesignColors.onSurfaceQuiet.on(brightness),
        surfaceContainerLow: DesignColors.surfaceLow.on(brightness),
        surfaceContainerHigh: DesignColors.surfaceHigh.on(brightness),
        inverseSurface: DesignColors.onSurface.on(brightness),
        outlineVariant: DesignColors.line.on(brightness),
        tertiary: DesignColors.info.on(brightness),
        tertiaryContainer: DesignColors.infoGround.on(brightness),
        onTertiaryContainer: DesignColors.onInfoGround.on(brightness),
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
