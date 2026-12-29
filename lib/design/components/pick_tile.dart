import 'package:flutter/material.dart';

import '../tokens/shape.dart';
import '../tokens/type.dart';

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
    return Semantics(
      button: true,
      selected: picked,
      child: Material(
        color: ground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Corner.lg),
          side: BorderSide(color: picked ? colors.primary : ground, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 100),
            child: Padding(
              padding: const EdgeInsets.all(Space.s8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: Space.s8,
                children: [
                  Icon(icon, size: Extent.iconLg),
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
