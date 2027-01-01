import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'large_text.dart';
import 'word_text.dart';

/// 방금 일어난 일을 알리는 어두운 줄. 저절로 사라지지 않는다.
class Toast extends StatelessWidget {
  const Toast(this.text, {this.icon, super.key});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final words = WordText(
      text,
      style: DesignText.bodySm.copyWith(color: DesignColors.onToast),
    );
    return Container(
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
        child: switch (icon) {
          null => words,
          final icon => Row(
            spacing: Space.s8,
            children: [
              Icon(
                icon,
                size: growingIcon(context, 20),
                color: DesignColors.onToast,
              ),
              Expanded(child: words),
            ],
          ),
        },
      ),
    );
  }
}
