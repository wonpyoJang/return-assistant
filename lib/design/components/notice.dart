import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'buttons.dart';

/// 이용자가 지금 알아야 할 문제를 알리는 노란 경고. 한 화면에 하나만 둔다.
class Notice extends StatelessWidget {
  /// 배너를 닫은 뒤에도 화면 안에 남는 안내.
  const Notice.card({
    required this.title,
    required String this.body,
    super.key,
  });

  /// 고르거나 적는 중에 끼어드는 한 줄.
  const Notice.line(this.title, {super.key}) : body = null;

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final isLine = body == null;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: Space.s16,
        vertical: isLine ? Space.s12 : Space.s20,
      ),
      decoration: BoxDecoration(
        color: DesignColors.warning,
        borderRadius: BorderRadius.circular(isLine ? Corner.md : Corner.lg),
      ),
      child: Semantics(liveRegion: isLine, child: _Message(title, body)),
    );
  }
}

/// 화면 위를 덮는 경고. 이용자가 버튼을 누를 때까지 남는다.
class TopNotice extends StatelessWidget {
  const TopNotice({
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
    super.key,
  });

  final String title;
  final String body;
  final String button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.dark,
    child: Material(
      color: DesignColors.warning,
      elevation: 12,
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(Corner.xl),
      ),
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s16,
            vertical: Space.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: Space.s16,
            children: [
              MergeSemantics(
                child: Semantics(
                  liveRegion: true,
                  child: _Message(title, body),
                ),
              ),
              MainButton(
                button,
                on: ButtonGround.warning,
                compact: true,
                onPressed: onPressed,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.title, this.body);
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    const ink = DesignColors.onWarning;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Space.s8,
      children: [
        const Icon(Icons.warning_amber_rounded, color: ink),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Space.s8,
            children: [
              Text(
                title,
                style: (body == null ? DesignText.titleSm : DesignText.titleMd)
                    .copyWith(color: ink),
              ),
              if (body case final body?)
                Text(body, style: DesignText.body.copyWith(color: ink)),
            ],
          ),
        ),
      ],
    );
  }
}
