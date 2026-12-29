import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/entity/fault_report.dart';
import '../labels.dart';
import '../../../../design/tokens/shape.dart';

class OutcomeView extends StatelessWidget {
  const OutcomeView({
    required this.picture,
    required this.title,
    required this.body,
    required this.report,
    required this.button,
    required this.onPressed,
    this.secondary,
    this.onSecondary,
    this.urgent = false,
    super.key,
  });

  final Widget picture;
  final String title;
  final String body;
  final FaultReport report;
  final String button;
  final VoidCallback onPressed;
  final String? secondary;
  final VoidCallback? onSecondary;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final pinned = pinsActions(context);
    final actions = Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        children: [
          // 아래에 두면 「신고하기」를 두 번 누른 이용자가 모르고 나가게 된다.
          if (secondary case final secondary?)
            TextButton(
              onPressed: onSecondary,
              child: Text(secondary, textAlign: TextAlign.center),
            ),
          FilledButton(
            onPressed: onPressed,
            child: Text(button, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: urgent
                              ? NoticeColors.ground
                              : colors.surfaceContainerLow,
                          foregroundColor: urgent
                              ? NoticeColors.ink
                              : colors.onSurface,
                          child: IconTheme.merge(
                            data: const IconThemeData(size: 38),
                            child: picture,
                          ),
                        ),
                        const SizedBox(height: 20),
                        MergeSemantics(
                          child: Semantics(
                            liveRegion: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: texts.headlineMedium,
                                  textScaler: MediaQuery.textScalerOf(
                                    context,
                                  ).clamp(maxScaleFactor: 2),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  body,
                                  style: texts.bodyLarge?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _Summary(report),
                      ],
                    ),
                  ),
                  if (!pinned) actions,
                ],
              ),
            ),
          ),
        ),
        if (pinned) actions,
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.report);
  final FaultReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Corner.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          for (final (label, value) in [
            (l10n.faultPartsLabel, report.parts.map(l10n.faultPart).join(', ')),
            (
              l10n.faultPhotoLabel,
              report.photo == null ? l10n.faultPhotoNone : l10n.faultPhotoOne,
            ),
          ]) ...[
            Text(
              label,
              style: texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            Text(value, style: texts.titleMedium),
          ],
        ],
      ),
    );
  }
}
