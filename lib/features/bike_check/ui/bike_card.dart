import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/ends_row.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/summary_card.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../domain/entity/bike.dart';

/// 엉뚱한 자전거를 빌리지 않게, 자전거에 적힌 번호와 견줄 번호를 가장 크게
/// 보인다.
class BikeCard extends StatelessWidget {
  const BikeCard(this.bike, {required this.onRide, super.key});
  final Bike bike;
  final VoidCallback onRide;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final large = isLargeText(context);
    final question = WordText(
      l10n.bikeQuestion,
      style: texts.headlineMedium,
      textScaler: titleScaler(context),
    );
    final compare = WordText(
      l10n.bikeCompare,
      style: texts.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
    );
    final facts = SummaryCard(
      child: Column(
        spacing: Space.s12,
        children: [
          for (final (label, value, style) in [
            (l10n.bikeNumber, bike.number.text, texts.headlineMedium),
            (
              l10n.bikeBattery,
              l10n.bikeBatteryPercent(bike.batteryPercent),
              texts.titleMedium,
            ),
            (
              l10n.bikeFare,
              l10n.ridingPerMinute(l10n.fare(bike.farePerMinute)),
              texts.titleMedium,
            ),
          ])
            MergeSemantics(
              child: EndsRow(
                start: WordText(
                  label,
                  style: texts.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                end: WordText(value, style: style),
              ),
            ),
        ],
      ),
    );
    return ActionsLayout(
      centered: true,
      actions: [MainButton(l10n.bikeRide, onPressed: onRide)],
      child: Padding(
        padding: const EdgeInsets.all(Space.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Space.s20,
          children: [
            // 큰 글자에서는 견줄 번호가 화면 밖으로 밀리지 않게 먼저 보인다.
            if (large) ...[
              Semantics(liveRegion: true, child: question),
              facts,
              compare,
            ] else ...[
              const SummaryCard(
                child: Center(child: Icon(Icons.pedal_bike, size: 120)),
              ),
              Semantics(
                liveRegion: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: Space.s8,
                  children: [question, compare],
                ),
              ),
              facts,
            ],
          ],
        ),
      ),
    );
  }
}
