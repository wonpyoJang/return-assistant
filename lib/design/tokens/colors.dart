import 'package:flutter/material.dart';

/// 밝은 화면과 어두운 화면에서 다른 색.
class Tone {
  const Tone(this.light, this.dark, {this.strong});
  final Color light;
  final Color dark;

  /// 휴대폰에서 「대비 증가」를 켰을 때 대신 쓸 색. 이미 뚜렷하면 없다.
  final Tone? strong;

  Color of(BuildContext context) => on(
    Theme.of(context).brightness,
    strong: MediaQuery.highContrastOf(context),
  );

  Color on(Brightness brightness, {bool strong = false}) =>
      switch ((this.strong, brightness)) {
        (final more?, _) when strong => more.on(brightness),
        (_, Brightness.light) => light,
        (_, Brightness.dark) => dark,
      };
}

/// 색은 생김새가 아니라 쓰임새로 부른다. 쓰는 곳은 docs/design/system.md에 있다.
abstract final class DesignColors {
  static const ink = Tone(Color(0xFF151618), Color(0xFFFFFFFF));
  static const onInk = Tone(Color(0xFFFFFFFF), Color(0xFF1B1B1B));
  static const surface = Tone(Color(0xFFFFFFFF), Color(0xFF131313));
  static const onSurface = Tone(Color(0xFF1B1B1B), Color(0xFFE2E2E2));
  static const onSurfaceQuiet = Tone(
    Color(0xFF6B6F76),
    Color(0xFFC6C6C6),
    strong: onSurfaceQuietStrong,
  );
  static const surfaceLow = Tone(Color(0xFFF4F5F7), Color(0xFF1B1B1B));
  static const surfaceHigh = Tone(Color(0xFFE7E9ED), Color(0xFF2A2A2A));
  static const line = Tone(
    Color(0xFFEDEEF1),
    Color(0xFF474747),
    strong: lineStrong,
  );
  static const info = Tone(
    Color(0xFF2F55D4),
    Color(0xFF9DB2FF),
    strong: infoStrong,
  );
  static const infoGround = Tone(Color(0xFFECEFFE), Color(0xFF1E2A52));
  static const onInfoGround = Tone(
    Color(0xFF2F55D4),
    Color(0xFFB7C6FF),
    strong: onInfoGroundStrong,
  );
  static const infoSoft = Tone(
    Color(0xFFAEBEFA),
    Color(0xFF4F66B8),
    strong: infoSoftStrong,
  );
  static const lost = Tone(
    Color(0xFFA35000),
    Color(0xFFFFB566),
    strong: lostStrong,
  );
  static const discount = Tone(
    Color(0xFFBC5B00),
    Color(0xFFDD7200),
    strong: discountStrong,
  );

  static const onSurfaceQuietStrong = Tone(
    Color(0xFF4A4E55),
    Color(0xFFE2E2E2),
  );
  static const lineStrong = Tone(Color(0xFF6B6F76), Color(0xFF9A9A9A));
  static const infoStrong = Tone(Color(0xFF1F3FA8), Color(0xFFBECBFF));
  static const onInfoGroundStrong = Tone(Color(0xFF1F3FA8), Color(0xFFD6DEFF));
  static const infoSoftStrong = Tone(Color(0xFF5C76DB), Color(0xFF7F93E6));
  static const lostStrong = Tone(Color(0xFF7A3C00), Color(0xFFFFC98A));
  static const discountStrong = Tone(Color(0xFF7F3D00), Color(0xFFFFA54D));

  static const warning = Color(0xFFFFC107);
  static const onWarning = Color(0xFF151618);
  static const member = Color(0xFFDD7200);
  static const onMember = Color(0xFF151618);
  static const memberGround = Color(0xFFFCEFDC);
  static const onMemberGround = Color(0xFFA35000);
  static const pin = Color(0xFF2B63F0);
  static const toast = Color(0xFF4A4C50);
  static const onToast = Color(0xFFFFFFFF);
  static const control = Color(0xFF3A3B3E);
  static const camera = Color(0xFF000000);
  static const onCamera = Color(0xFFFFFFFF);
  static const cameraChip = Color(0xF2FFFFFF);
  static const cameraOff = Color(0xFF8A8D93);
  static const cameraTip = Color(0xFF222325);
  static const cameraSide = Color(0x59000000);
  static const covered = Color(0x80000000);
  static const scrim = Color(0x99000000);
  static const scrimStrong = Color(0xD1000000);
}
