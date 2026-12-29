import 'package:flutter/material.dart';

import '../labels.dart';
import '../../../../design/tokens/shape.dart';
import '../../../../design/components/summary_card.dart';

class PhotoTile extends StatelessWidget {
  const PhotoTile({required this.attached, required this.onTap, super.key});
  final bool attached;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Semantics(
      button: true,
      child: SummaryCard(
        onTap: onTap,
        child: Row(
          spacing: 14,
          children: [
            Icon(
              attached ? Icons.check_circle : Icons.photo_camera_outlined,
              size: Extent.iconLg,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attached ? l10n.faultPhotoAttached : l10n.cameraShoot,
                    style: texts.titleMedium,
                  ),
                  Text(
                    attached ? l10n.faultPhotoRetake : l10n.faultPhotoSkip,
                    style: texts.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
