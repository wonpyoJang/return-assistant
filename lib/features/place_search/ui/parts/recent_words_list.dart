import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/ends_row.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../../application/state/recent_words_notifier.dart';
import 'quiet_note.dart';

class RecentWordsList extends ConsumerWidget {
  const RecentWordsList({required this.onPick, super.key});
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(recentWordsProvider).value?.words ?? const [];
    if (words.isEmpty) return const SizedBox();
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(recentWordsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.s20, 0, Space.s8, 0),
          child: EndsRow(
            start: Semantics(
              header: true,
              child: WordText(
                l10n.placeRecent,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            end: QuietButton(
              l10n.placeRecentClear,
              onPressed: () => unawaited(notifier.clear()),
            ),
          ),
        ),
        for (final word in words)
          _Word(
            word,
            key: ValueKey(word),
            onPick: () => onPick(word),
            onRemove: () => unawaited(notifier.remove(word)),
          ),
        QuietNote(l10n.placeRecentNote),
      ],
    );
  }
}

class _Word extends StatelessWidget {
  const _Word(
    this.word, {
    required this.onPick,
    required this.onRemove,
    super.key,
  });
  final String word;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: onPick,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.fromLTRB(Space.s20, 8, 0, 8),
                  child: Row(
                    spacing: 14,
                    children: [
                      Icon(Icons.schedule, size: growingIcon(context, 20)),
                      Expanded(child: WordText(word, style: texts.bodyLarge)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context).placeRecentRemove(word),
            onPressed: onRemove,
            icon: Icon(Icons.close, size: growingIcon(context, Extent.iconSm)),
          ),
          const SizedBox(width: Space.s8),
        ],
      ),
    );
  }
}
