import 'package:flutter/material.dart';

const _ink = Color(0xFF151618);

/// 전기 동력을 나타내는 그림에만 쓴다. 글자에는 대비가 모자란다.
const boltColor = Color(0xFFFFC107);

/// 카메라 위에 겹치는 것은 화면 밝기와 상관없이 늘 어둡다.
abstract final class CameraColors {
  static const backdrop = Colors.black;
  static const onBackdrop = Colors.white;
  static const chip = Color(0xF2FFFFFF);
  static const onChip = _ink;
  static const shutterOff = Color(0xFF8A8D93);
}

ThemeData appTheme(Brightness brightness) {
  final seeded = ColorScheme.fromSeed(
    seedColor: _ink,
    brightness: brightness,
    dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
  );
  final colors = switch (brightness) {
    Brightness.light => seeded.copyWith(
      primary: _ink,
      surface: Colors.white,
      surfaceContainerLow: const Color(0xFFF4F5F7),
      surfaceContainerHigh: const Color(0xFFE7E9ED),
      inverseSurface: _ink,
      tertiary: const Color(0xFF2F55D4),
      tertiaryContainer: const Color(0xFFECEFFE),
      onTertiaryContainer: const Color(0xFF2F55D4),
    ),
    Brightness.dark => seeded.copyWith(
      tertiary: const Color(0xFF9DB2FF),
      tertiaryContainer: const Color(0xFF1E2A52),
      onTertiaryContainer: const Color(0xFFB7C6FF),
    ),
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
      titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, letterSpacing: 0.25),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

/// 글자가 아주 크면 버튼이 안내를 가리므로 글과 함께 스크롤한다.
bool pinsActions(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) <= 15;
