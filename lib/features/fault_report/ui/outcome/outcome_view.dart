import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/summary_card.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/layouts/outcome_layout.dart';

import '../../domain/entity/fault_report.dart';
import '../labels.dart';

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
  Widget build(BuildContext context) => OutcomeLayout(
    picture: picture,
    title: title,
    body: body,
    urgent: urgent,
    details: _Summary(report),
    actions: [
      // 아래에 두면 「신고하기」를 두 번 누른 이용자가 모르고 나가게 된다.
      if (secondary case final secondary?)
        QuietButton(secondary, onPressed: onSecondary),
      MainButton(button, onPressed: onPressed),
    ],
  );
}

class _Summary extends StatelessWidget {
  const _Summary(this.report);
  final FaultReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return SummaryCard(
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
            WordText(
              label,
              style: texts.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            WordText(value, style: texts.titleMedium),
          ],
        ],
      ),
    );
  }
}
