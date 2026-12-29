import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../labels.dart';

/// 카메라가 안 되어도 신고는 보낼 수 있어야 한다.
class NoCamera extends StatelessWidget {
  const NoCamera({required this.onClose, super.key});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.faultNoCameraTitle,
              style: texts.headlineMedium?.copyWith(
                color: CameraColors.onBackdrop,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.faultNoCameraBody,
              style: texts.bodyLarge?.copyWith(color: CameraColors.onBackdrop),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: CameraColors.onBackdrop,
                foregroundColor: CameraColors.backdrop,
              ),
              onPressed: onClose,
              child: Text(l10n.faultNoCameraBack, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}
