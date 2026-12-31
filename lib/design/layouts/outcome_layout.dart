import 'package:flutter/material.dart';

import '../components/large_text.dart';
import '../components/word_text.dart';
import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'actions_layout.dart';

/// 하던 일이 어떻게 됐는지, 이제 무엇을 하면 되는지 한 화면으로 말한다.
class OutcomeLayout extends StatelessWidget {
  const OutcomeLayout({
    required this.picture,
    required this.title,
    required this.body,
    this.actions = const [],
    this.details,
    this.urgent = false,
    super.key,
  });

  final Widget picture;
  final String title;
  final String body;

  /// 두 개까지. 주 버튼을 맨 아래에 둔다.
  final List<Widget> actions;

  /// 보낸 내용처럼 글 아래에 덧붙이는 것.
  final Widget? details;

  /// 이용자가 바로 손써야 할 때만 노란색으로 말한다.
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ActionsLayout(
      centered: true,
      actions: actions,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.s20,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: urgent
                  ? DesignColors.warning
                  : colors.surfaceContainerLow,
              foregroundColor: urgent
                  ? DesignColors.onWarning
                  : colors.onSurface,
              child: IconTheme.merge(
                data: const IconThemeData(size: 38),
                child: ExcludeSemantics(child: picture),
              ),
            ),
            MergeSemantics(
              child: Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Space.s8,
                  children: [
                    WordText(
                      title,
                      style: DesignText.titleXl,
                      textScaler: titleScaler(context),
                    ),
                    WordText(
                      body,
                      style: DesignText.body.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ?details,
          ],
        ),
      ),
    );
  }
}
