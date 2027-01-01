import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';

import '../labels.dart';

/// 카메라가 안 되어도 신고는 보낼 수 있어야 한다.
class NoCamera extends StatelessWidget {
  const NoCamera({required this.onClose, this.onSettings, super.key});
  final VoidCallback onClose;

  /// 카메라를 막아 두었을 때만 있다.
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return NoCameraLayout(
      title: l10n.faultNoCameraTitle,
      body: onSettings == null
          ? l10n.faultNoCameraBody
          : l10n.faultCameraDeniedBody,
      button: l10n.faultNoCameraBack,
      onPressed: onClose,
      settings: l10n.openSettings,
      onSettings: onSettings,
    );
  }
}
