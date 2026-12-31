import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../../domain/entity/parking_record.dart';
import '../labels.dart';

class RecordRow extends StatelessWidget {
  const RecordRow(this.record, {required this.onTap, super.key});
  final ParkingRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, :brightness) = Theme.of(context);
    final ParkingRecord(:score, :broken) = record;
    final points = WordText(
      l10n.parkingScore(score),
      style: score == null
          ? DesignText.bodySm.copyWith(color: colors.onSurfaceVariant)
          : DesignText.titleSm,
    );
    // 글자가 아주 크면 옆에 둘 자리가 없다.
    final beside = pinsActions(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: Extent.touch),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s24,
              vertical: Space.s12,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.outlineVariant)),
            ),
            child: Row(
              spacing: Space.s12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WordText(
                        l10n.parkingWhen(record.parkedAt, now: clock.now()),
                        style: DesignText.titleSm,
                      ),
                      WordText(
                        l10n.parkingSummary(broken),
                        style: DesignText.bodySm.copyWith(
                          color: broken == null || broken.isEmpty
                              ? colors.onSurfaceVariant
                              : DesignColors.lost.on(brightness),
                        ),
                      ),
                      if (!beside) points,
                    ],
                  ),
                ),
                if (beside) points,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
