import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';

/// 목록 끝에 붙이는 작은 설명.
class QuietNote extends StatelessWidget {
  const QuietNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.s20, vertical: 14),
      child: WordText(
        text,
        style: texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
      ),
    );
  }
}
