import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/value_object/fault_part.dart';
import '../labels.dart';
import '../../../../design/tokens/shape.dart';

class PartGrid extends StatelessWidget {
  const PartGrid({required this.picked, required this.onToggle, super.key});
  final Set<FaultPart> picked;
  final ValueChanged<FaultPart>? onToggle;

  @override
  Widget build(BuildContext context) {
    const parts = FaultPart.values;
    // 글자가 아주 크면 세 칸에 낱말이 들어가지 않는다.
    final columns = pinsActions(context) ? 3 : 1;
    return Column(
      spacing: 8,
      children: [
        for (var first = 0; first < parts.length; first += columns)
          IntrinsicHeight(
            child: Row(
              spacing: 8,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final part in parts.skip(first).take(columns))
                  Expanded(
                    child: _PartTile(
                      part: part,
                      picked: picked.contains(part),
                      onTap: onToggle == null ? null : () => onToggle!(part),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PartTile extends StatelessWidget {
  const _PartTile({
    required this.part,
    required this.picked,
    required this.onTap,
  });

  final FaultPart part;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    final ground = picked ? colors.surface : colors.surfaceContainerLow;
    return Semantics(
      button: true,
      selected: picked,
      child: Material(
        color: ground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.lg),
          side: BorderSide(color: picked ? colors.onSurface : ground, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 100),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  Icon(part.icon, size: 28),
                  Text(
                    AppLocalizations.of(context).faultPart(part),
                    textAlign: TextAlign.center,
                    style: texts.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
