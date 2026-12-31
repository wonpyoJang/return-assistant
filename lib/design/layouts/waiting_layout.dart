import 'package:flutter/material.dart';

import '../components/large_text.dart';
import '../components/word_text.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';

/// 기다리는 화면의 틀. 제목은 위에, 움직이는 그림은 화면 가운데쯤에 둔다. 글자가 크면 스크롤한다.
class WaitingLayout extends StatelessWidget {
  const WaitingLayout({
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
    final colors = Theme.of(context).colorScheme;
    return CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.s24,
              72,
              Space.s24,
              Space.s24,
            ),
            child: Column(
              children: [
                MergeSemantics(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      children: [
                        WordText(
                          title,
                          textAlign: TextAlign.center,
                          style: DesignText.titleLg,
                          textScaler: titleScaler(context),
                        ),
                        if (body case final body?) ...[
                          const SizedBox(height: Space.s8),
                          WordText(
                            body,
                            textAlign: TextAlign.center,
                            style: DesignText.bodySm.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Space.s32),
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
