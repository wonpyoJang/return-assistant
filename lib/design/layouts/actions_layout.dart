import 'package:flutter/material.dart';

import '../components/large_text.dart';
import '../components/reading_width.dart';
import '../tokens/shape.dart';

/// 글자가 아주 크면 버튼이 안내를 가리므로 글과 함께 스크롤한다.
bool pinsActions(BuildContext context) => !isLargeText(context);

/// 글은 스크롤하고 버튼은 아래에 고정한다.
class ActionsLayout extends StatelessWidget {
  const ActionsLayout({
    required this.child,
    required this.actions,
    this.centered = false,
    super.key,
  });

  final Widget child;

  /// 두 개까지. 주 버튼을 맨 아래에 둔다.
  final List<Widget> actions;

  /// 글이 짧으면 화면 가운데에 둔다.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final pinned = pinsActions(context);
    final buttons = ReadingWidth(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.s20,
          Space.s8,
          Space.s20,
          Space.s16,
        ),
        child: Column(spacing: pinned ? 0 : Space.s12, children: actions),
      ),
    );
    final words = LargeTextScroll(
      child: Column(
        children: [
          ReadingWidth(child: child),
          if (!pinned) buttons,
        ],
      ),
    );
    return Column(
      children: [
        Expanded(child: centered ? Center(child: words) : words),
        if (pinned) buttons,
      ],
    );
  }
}
