import 'package:flutter/material.dart';

const _brand = Color(0xFF0B6E4F);

/// 카메라 위에 겹치는 것은 화면 밝기와 상관없이 늘 어둡다.
abstract final class CameraColors {
  static const backdrop = Color(0xFF1B211F);
  static const chip = Color(0xE61B211F);
  static const onBackdrop = Colors.white;
}

ThemeData appTheme(Brightness brightness) {
  final seeded = ColorScheme.fromSeed(
    seedColor: _brand,
    brightness: brightness,
  );
  final colors = switch (brightness) {
    Brightness.light => seeded.copyWith(
      primary: _brand,
      surface: Colors.white,
      surfaceContainerLow: const Color(0xFFF4F6F5),
      surfaceContainerHigh: const Color(0xFFE9EDEB),
      inverseSurface: const Color(0xFF1B211F),
    ),
    Brightness.dark => seeded,
  };
  return ThemeData(
    colorScheme: colors,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 26,
        height: 1.3,
        letterSpacing: 0.25,
        fontWeight: FontWeight.w800,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        letterSpacing: 0.25,
        fontWeight: FontWeight.w800,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, letterSpacing: 0.25),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
