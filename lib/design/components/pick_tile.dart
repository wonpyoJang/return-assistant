import 'package:flutter/material.dart';

import '../tokens/shape.dart';
import '../tokens/type.dart';
import '../tokens/window.dart';
import 'large_text.dart';
import 'word_text.dart';

/// 여러 개 가운데 고르는 칸. 고른 것은 색만이 아니라 테두리로도 구분한다.
class PickTile extends StatelessWidget {
  const PickTile({
    required this.icon,
    required this.label,
    required this.picked,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ground = picked ? colors.surface : colors.surfaceContainerLow;
    final large = isLargeText(context);
    final picture = Icon(icon, size: growingIcon(context, Extent.iconLg));
    return Semantics(
      button: true,
      selected: picked,
      child: Material(
        color: ground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.lg),
          side: BorderSide(
            color: picked ? colors.primary : (large ? colors.outline : ground),
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: large
                  ? Extent.button
                  : (isShortWindow(context) ? 72 : 100),
            ),
            child: Padding(
              padding: EdgeInsets.all(large ? Space.s12 : Space.s8),
              child: large
                  ? Row(
                      spacing: Space.s12,
                      children: [
                        picture,
                        Expanded(
                          child: WordText(label, style: DesignText.label),
                        ),
                        if (picked)
                          Icon(Icons.check_circle, size: growingIcon(context)),
                      ],
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: Space.s8,
                      children: [
                        picture,
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: DesignText.label,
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
