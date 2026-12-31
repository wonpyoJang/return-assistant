import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../../domain/entity/return_place.dart';

class PlaceRow extends StatelessWidget {
  const PlaceRow(this.place, {required this.onTap, super.key});

  /// 글자가 보통 크기일 때의 높이. 불러오는 동안 이만큼 자리를 비워 둔다.
  static const height = 72.0;

  final ReturnPlace place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final distance = Text(
      AppLocalizations.of(context).placeMeters(place.meters),
      style: texts.labelLarge,
    );
    // 글자가 아주 크면 옆에 둘 자리가 없다.
    final beside = pinsActions(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: height),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s20,
              vertical: Space.s12,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.outlineVariant)),
            ),
            child: Row(
              spacing: 14,
              children: [
                if (beside)
                  Icon(Icons.place_outlined, size: growingIcon(context, 20)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WordText(place.name, style: texts.titleMedium),
                      WordText(
                        place.detail,
                        style: texts.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (!beside) distance,
                    ],
                  ),
                ),
                if (beside) distance,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
