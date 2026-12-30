import 'package:flutter/material.dart';

/// 더스윙 앱의 글자와 모양이 가장 비슷한 글꼴. 굵기는 400과 600만 넣었다.
const designFont = 'SUIT';

const _strong = FontWeight.w600;

TextStyle _style(double size, double height, [FontWeight? weight]) => TextStyle(
  fontFamily: designFont,
  fontSize: size,
  height: height,
  letterSpacing: 0,
  fontWeight: weight ?? FontWeight.w400,
);

abstract final class DesignText {
  static final display = _style(32, 1.25, _strong);
  static final titleXl = _style(28, 1.3, _strong);
  static final titleLg = _style(24, 1.35, _strong);
  static final titleMd = _style(20, 1.3, _strong);
  static final titleSm = _style(16, 1.5, _strong);
  static final body = _style(16, 1.5);
  static final bodySm = _style(14, 1.43);
  static final label = _style(14, 1.43, _strong);
  static final caption = _style(12, 1.33);
}
