import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../../application/state/near_places_provider.dart';
import '../../domain/entity/return_place.dart';
import 'place_row.dart';
import 'quiet_note.dart';

/// 달리다 멈춘 사람이 글자를 치지 않고 고르게 한다.
class NearPlaces extends ConsumerWidget {
  const NearPlaces({required this.onChoose, super.key});
  final ValueChanged<ReturnPlace> onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final near = ref.watch(nearPlacesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.s20,
            Space.s20,
            Space.s20,
            Space.s4,
          ),
          child: Semantics(
            header: true,
            child: WordText(
              l10n.placeNear,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ),
        // 답이 왔을 때 아래의 최근에 찾은 곳이 밀리면 잘못 누른다.
        if (near.isLoading)
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: PlaceRow.height * nearPlacesLimit,
            ),
            child: QuietNote(l10n.placeSearching),
          )
        else ...[
          if (near.value case Ok(value: final places))
            for (final place in places)
              PlaceRow(place, onTap: () => onChoose(place))
          else ...[
            QuietNote(l10n.placeNearFailed),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s8),
              child: QuietButton(
                l10n.placeRetry,
                onPressed: () => ref.invalidate(nearPlacesProvider),
              ),
            ),
          ],
        ],
        if (!near.isLoading && near.value is Ok) QuietNote(l10n.placeSample),
      ],
    );
  }
}
