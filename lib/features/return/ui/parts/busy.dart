import 'package:flutter/material.dart';

/// 제목은 위에, 움직이는 그림은 화면 가운데쯤에 둔다. 글자가 크면 스크롤한다.
class Busy extends StatelessWidget {
  const Busy({
    required this.title,
    required this.picture,
    this.body,
    super.key,
  });
  final String title;
  final String? body;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
            child: Column(
              children: [
                MergeSemantics(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      children: [
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: texts.headlineSmall,
                        ),
                        if (body case final body?) ...[
                          const SizedBox(height: 8),
                          Text(
                            body,
                            textAlign: TextAlign.center,
                            style: texts.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Expanded(
                  child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: ExcludeSemantics(child: picture),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
