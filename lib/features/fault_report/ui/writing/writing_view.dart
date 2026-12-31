import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/components/notice.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';

import '../../domain/entity/fault_report.dart';
import '../../domain/value_object/fault_part.dart';
import '../labels.dart';
import 'part_grid.dart';
import 'photo_tile.dart';

class WritingView extends StatelessWidget {
  const WritingView({
    required this.report,
    required this.sending,
    required this.onToggle,
    required this.onPhoto,
    required this.onSend,
    required this.onClose,
    super.key,
  });

  final FaultReport report;
  final bool sending;
  final ValueChanged<FaultPart> onToggle;
  final VoidCallback onPhoto;
  final VoidCallback onSend;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Column(
      children: [
        Row(
          children: [
            BackButton(
              style: growingButton(context),
              onPressed: sending ? null : onClose,
            ),
            Expanded(
              child: Text(
                l10n.faultTitle,
                textAlign: TextAlign.center,
                textScaler: titleScaler(context),
                style: texts.titleMedium,
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        Expanded(
          child: ActionsLayout(
            actions: [
              MainButton(
                sending ? l10n.faultSending : l10n.faultSend,
                live: sending,
                onPressed: report.canSend && !sending ? onSend : null,
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WordText(
                    l10n.faultQuestion,
                    style: texts.headlineSmall,
                    textScaler: titleScaler(context),
                  ),
                  const SizedBox(height: 6),
                  WordText(
                    l10n.faultPickMany,
                    style: texts.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  PartGrid(
                    picked: report.parts,
                    onToggle: sending ? null : onToggle,
                  ),
                  if (report.shouldStopRiding) ...[
                    const SizedBox(height: 16),
                    Notice.line(l10n.faultUnsafe),
                  ],
                  const SizedBox(height: 16),
                  PhotoTile(
                    attached: report.photo != null,
                    onTap: sending ? null : onPhoto,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
