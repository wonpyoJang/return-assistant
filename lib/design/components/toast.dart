import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'word_text.dart';

/// 방금 일어난 일을 알리는 어두운 줄. 저절로 사라지지 않는다.
class Toast extends StatelessWidget {
  const Toast(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(
      horizontal: Space.s16,
      vertical: Space.s12,
    ),
    decoration: BoxDecoration(
      color: DesignColors.toast,
      borderRadius: BorderRadius.circular(Corner.sm),
    ),
    child: Semantics(
      liveRegion: true,
      child: WordText(
        text,
        style: DesignText.bodySm.copyWith(color: DesignColors.onToast),
      ),
    ),
  );
}
