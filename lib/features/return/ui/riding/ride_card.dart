import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';

import '../labels.dart';
import 'pin_dot.dart';

/// 화면을 채우려고 지어낸 값. 자전거에서 읽지 않는다.
const _sampleKilometersPerMinute = 0.11;
const _sampleBattery = 90;

class RideCard extends StatelessWidget {
  const RideCard({required this.minutes, this.placeBar, super.key});
  final int minutes;
  final Widget? placeBar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        isShortWindow(context) ? 12 : 28,
        12,
        12,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(Corner.lg),
        ),
      ),
      child: ReadingWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: EndsRow(
                start: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WordText(
                      l10n.ridingTitle(minutes),
                      style: texts.headlineSmall,
                      textScaler: titleScaler(context),
                    ),
                    const SizedBox(height: 4),
                    WordText(
                      l10n.ridingDistance(
                        (minutes * _sampleKilometersPerMinute * 10).round() /
                            10,
                      ),
                      style: texts.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                end: Semantics(
                  label: l10n.ridingBattery(_sampleBattery),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$_sampleBattery%',
                        style: texts.bodyLarge?.copyWith(height: 1),
                      ),
                      const SizedBox(width: 8),
                      const _Battery(),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: colors.tertiaryContainer,
                borderRadius: BorderRadius.circular(Corner.md),
              ),
              child: EndsRow(
                start: Text.rich(
                  TextSpan(
                    children: [
                      const WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: PinDot(size: 12, halo: 3),
                        ),
                      ),
                      TextSpan(
                        text: keepWords(context, l10n.ridingAddress),
                        semanticsLabel: l10n.ridingAddress,
                      ),
                    ],
                  ),
                  style: texts.bodyMedium,
                ),
                end: WordText(
                  l10n.ridingReturnZone,
                  style: texts.bodyMedium?.copyWith(
                    color: colors.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (placeBar case final bar?) ...[const SizedBox(height: 8), bar],
          ],
        ),
      ),
    );
  }
}

class _Battery extends StatelessWidget {
  const _Battery();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 27,
          height: 17,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            border: Border.all(color: colors.outline),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Row(
            spacing: 1.5,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var cell = 0; cell < 4; cell++)
                Expanded(child: ColoredBox(color: colors.onSurface)),
            ],
          ),
        ),
        Container(width: 2, height: 7, color: colors.outline),
      ],
    );
  }
}
