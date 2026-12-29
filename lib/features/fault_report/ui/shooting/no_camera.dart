import 'package:flutter/material.dart';
import 'package:return_assistant/design/layouts/shooting_layout.dart';

import '../labels.dart';

/// 카메라가 안 되어도 신고는 보낼 수 있어야 한다.
class NoCamera extends StatelessWidget {
  const NoCamera({required this.onClose, super.key});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return NoCameraLayout(
      title: l10n.faultNoCameraTitle,
      body: l10n.faultNoCameraBody,
      button: l10n.faultNoCameraBack,
      onPressed: onClose,
    );
  }
}
