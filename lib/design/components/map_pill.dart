import 'package:flutter/material.dart';

import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'large_text.dart';
import 'word_text.dart';

/// 지도 위에 떠 있는 작은 버튼. 누를 수 없으면 스크린 리더가 읽지 않는다.
class MapPill extends StatelessWidget {
  const MapPill({
    required this.icon,
    required this.label,
    this.onTap,
    super.key,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: onTap == null,
    child: Semantics(
      button: true,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: const StadiumBorder(),
        elevation: 3,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: Extent.touch),
            padding: const EdgeInsets.symmetric(
              horizontal: Space.s16,
              vertical: Space.s8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.s4,
              children: [
                Icon(icon, size: growingIcon(context, Extent.iconSm)),
                Flexible(
                  child: WordText(
                    label,
                    // 지도 위의 자리가 좁아 덜 키운다.
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 2),
                    style: DesignText.label,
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
