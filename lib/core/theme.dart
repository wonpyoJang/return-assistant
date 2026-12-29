import 'package:flutter/material.dart';

import 'screen_slide.dart';

const _ink = Color(0xFF151618);

/// 더스윙 앱의 글자와 모양이 가장 비슷한 글꼴. 굵기는 400과 600만 넣었다.
const _font = 'SUIT';

/// 더스윙 앱의 화면에서 보고 맞춘 색.
abstract final class HostColors {
  /// 그림에만 쓴다. 글자에는 대비가 모자란다.
  static const bolt = Color(0xFFFFC107);

  /// 원본(FC8A06)보다 어둡다. 흰 그림과의 대비가 3대 1은 되어야 보인다.
  static const membership = Color(0xFFDD7200);
  static const onMembership = _ink;

  /// [membership]은 밝은 바탕에서 글자로 읽기에 흐리다.
  static const discountOnLight = Color(0xFFBC5B00);
  static const badge = Color(0xFFFCEFDC);
  static const onBadge = Color(0xFFA35000);
  static const toast = Color(0xFF4A4C50);
  static const pin = Color(0xFF2B63F0);
  static const onSaved = Color(0xFF26272A);
}

/// 반납 완료 화면의 AI 결과 칸. 밝기와 상관없이 늘 어둡다.
abstract final class JudgeCardColors {
  static const night = Color(0xFF05070D);
  static const glow = Color(0xFF123C86);
  static const quiet = Color(0xFFB9BDC6);
  static const highlight = Color(0xFF9AD5FF);
  static const footer = Color(0xFF93D3FD);
}

/// 이용자가 지금 봐야 할 문제를 말하는 곳. 낮에도 밤에도 눈에 띄도록 늘 노랗다.
abstract final class NoticeColors {
  static const ground = HostColors.bolt;
  static const ink = _ink;
}

/// 카메라 위에 겹치는 것은 화면 밝기와 상관없이 늘 어둡다.
abstract final class CameraColors {
  static const backdrop = Colors.black;
  static const onBackdrop = Colors.white;
  static const chip = Color(0xF2FFFFFF);
  static const onChip = _ink;
  static const tip = Color(0xFF222325);
  static const side = Color(0x59000000);
  static const scrim = Color(0xD1000000);
  static const popupScrim = Color(0x99000000);
  static const close = Color(0xFF3A3B3E);
  static const shutterOff = Color(0xFF8A8D93);
  static const fakeScene = Color(0xFF55585E);
}

/// 노란 바탕 위의 버튼은 어두운 화면에서도 검다.
final noticeButton = FilledButton.styleFrom(
  backgroundColor: NoticeColors.ink,
  foregroundColor: Colors.white,
);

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
      onSurfaceVariant: const Color(0xFF6B6F76),
      outlineVariant: const Color(0xFFEDEEF1),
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
    fontFamily: _font,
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
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        height: 1.3,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: TextStyle(
        fontSize: 24,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        letterSpacing: 0,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5, letterSpacing: 0),
      bodyMedium: TextStyle(letterSpacing: 0),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        textStyle: const TextStyle(
          fontFamily: _font,
          fontSize: 16,
          letterSpacing: 0,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// 글자가 아주 크면 버튼이 안내를 가리므로 글과 함께 스크롤한다.
bool pinsActions(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) <= 15;
