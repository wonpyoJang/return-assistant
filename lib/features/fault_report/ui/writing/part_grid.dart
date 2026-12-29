import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/pick_tile.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';

import '../../domain/value_object/fault_part.dart';
import '../labels.dart';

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
                    child: PickTile(
                      icon: part.icon,
                      label: AppLocalizations.of(context).faultPart(part),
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
