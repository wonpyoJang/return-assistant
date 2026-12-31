import 'package:flutter/material.dart';

import 'large_text.dart';

/// 붙어 있어야 읽히는 곳. 한글과 숫자 사이(「1,750원」)와 뒤의 문장 부호 앞.
final _insideWord = RegExp(r'([\uAC00-\uD7A3\d])(?=[\uAC00-\uD7A3.,!?])');

/// 보통 글자의 너비에 맞춰 문장 가운데에 넣은 줄바꿈.
final _breakInSentence = RegExp(r'([^.!?\n])\n');

/// Flutter에는 한국어를 낱말로만 나누는 설정이 없어, 글자 사이에 줄을 바꾸지
/// 말라는 보이지 않는 글자(U+2060)를 넣는다. 화면 읽기에는 원래 글을 준다.
String keepWords(BuildContext context, String text) => isLargeText(context)
    ? text
          .replaceAllMapped(_breakInSentence, (one) => '${one[1]} ')
          .replaceAllMapped(_insideWord, (one) => '${one[1]}\u2060')
          // 줄이 가운뎃점으로 시작하지 않게 앞말에 붙인다.
          .replaceAll(' ·', '\u00A0·')
    : text;

/// 큰 글자에서 「주세/요」처럼 낱말 가운데가 끊기지 않게 하는 글.
class WordText extends StatelessWidget {
  const WordText(
    this.text, {
    this.style,
    this.textAlign,
    this.textScaler,
    super.key,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextScaler? textScaler;

  @override
  Widget build(BuildContext context) => Text(
    keepWords(context, text),
    semanticsLabel: text,
    style: style,
    textAlign: textAlign,
    textScaler: textScaler,
  );
}
