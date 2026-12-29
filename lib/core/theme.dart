import 'package:flutter/material.dart';

import '../design/tokens/colors.dart';
import '../design/tokens/type.dart';
import 'screen_slide.dart';

// 아래 세 이름은 화면을 디자인 부품으로 옮기면서 없앤다. 값은 토큰에만 있다.
abstract final class HostColors {
  static const bolt = DesignColors.warning;
  static const membership = DesignColors.member;
  static const onMembership = DesignColors.onMember;
  static const badge = DesignColors.memberGround;
  static const onBadge = DesignColors.onMemberGround;
  static const toast = DesignColors.toast;
  static const pin = DesignColors.pin;
  static const onSaved = DesignColors.onMember;
}

abstract final class NoticeColors {
  static const ground = DesignColors.warning;
  static const ink = DesignColors.onWarning;
}

abstract final class CameraColors {
  static const backdrop = DesignColors.camera;
  static const onBackdrop = DesignColors.onCamera;
  static const chip = DesignColors.cameraChip;
  static const onChip = DesignColors.onWarning;
  static const tip = DesignColors.cameraTip;
  static const side = DesignColors.cameraSide;
  static const scrim = DesignColors.scrimStrong;
  static const popupScrim = DesignColors.scrim;
  static const close = DesignColors.control;
  static const shutterOff = DesignColors.cameraOff;
}

/// 노란 바탕 위의 버튼은 어두운 화면에서도 검다.
final noticeButton = FilledButton.styleFrom(
  backgroundColor: DesignColors.onWarning,
  foregroundColor: DesignColors.onToast,
);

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
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        textStyle: DesignText.titleSm,
      ),
    ),
  );
}

/// 글자가 아주 크면 버튼이 안내를 가리므로 글과 함께 스크롤한다.
bool pinsActions(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) <= 15;
