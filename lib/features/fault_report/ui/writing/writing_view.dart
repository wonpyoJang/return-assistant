import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/entity/fault_report.dart';
import '../../domain/value_object/fault_part.dart';
import '../labels.dart';
import 'part_grid.dart';
import 'photo_tile.dart';
import '../../../../design/tokens/shape.dart';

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
    final pinned = pinsActions(context);
    final send = Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: FilledButton(
        onPressed: report.canSend && !sending ? onSend : null,
        child: sending
            ? Semantics(
                liveRegion: true,
                child: Text(l10n.faultSending, textAlign: TextAlign.center),
              )
            : Text(l10n.faultSend, textAlign: TextAlign.center),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            BackButton(onPressed: sending ? null : onClose),
            Expanded(
              child: Text(
                l10n.faultTitle,
                textAlign: TextAlign.center,
                textScaler: MediaQuery.textScalerOf(
                  context,
                ).clamp(maxScaleFactor: 1.5),
                style: texts.titleMedium,
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.faultQuestion,
                        style: texts.headlineSmall,
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 2),
                      ),
                      const SizedBox(height: 6),
                      Text(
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
                        const _Unsafe(),
                      ],
                      const SizedBox(height: 16),
                      PhotoTile(
                        attached: report.photo != null,
                        onTap: sending ? null : onPhoto,
                      ),
                    ],
                  ),
                ),
                if (!pinned) send,
              ],
            ),
          ),
        ),
        if (pinned) send,
      ],
    );
  }
}

class _Unsafe extends StatelessWidget {
  const _Unsafe();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: NoticeColors.ground,
        borderRadius: BorderRadius.circular(Corner.md),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.warning_rounded, color: NoticeColors.ink),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                AppLocalizations.of(context).faultUnsafe,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: NoticeColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
