import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

class ParkingHeader extends StatelessWidget {
  const ParkingHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Space.s24,
      Space.s4,
      Space.s24,
      Space.s12,
    ),
    child: Semantics(
      header: true,
      child: WordText(
        title,
        style: DesignText.titleLg,
        textScaler: titleScaler(context),
      ),
    ),
  );
}
