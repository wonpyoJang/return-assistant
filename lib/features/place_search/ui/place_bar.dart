import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../application/state/chosen_place_notifier.dart';

/// 주행 화면에 놓는 한 줄. 고르기 전에는 찾기 버튼, 고른 뒤에는 그 곳이다.
class PlaceBar extends ConsumerWidget {
  const PlaceBar({required this.onSearch, super.key});
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final place = ref.watch(chosenPlaceProvider);
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corner.md),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              child: InkWell(
                onTap: onSearch,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: Extent.touch),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: Space.s8,
                    ),
                    child: Row(
                      spacing: 10,
                      children: [
                        Icon(
                          place == null ? Icons.search : Icons.place_outlined,
                          size: growingIcon(context, 20),
                        ),
                        Expanded(
                          child: WordText(
                            place == null
                                ? l10n.placeSearch
                                : '${place.name} '
                                      '${l10n.placeMeters(place.meters)}',
                            style: texts.labelLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (place != null)
            IconButton(
              tooltip: l10n.placeChosenClear,
              onPressed: ref.read(chosenPlaceProvider.notifier).clear,
              icon: Icon(
                Icons.close,
                size: growingIcon(context, Extent.iconSm),
              ),
            ),
        ],
      ),
    );
  }
}
