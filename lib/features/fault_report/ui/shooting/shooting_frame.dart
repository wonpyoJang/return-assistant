import 'package:flutter/material.dart';
import 'package:return_assistant/design/layouts/shooting_layout.dart';

import '../labels.dart';

/// 반납과 달리 서두를 일이 없어 시간을 재지 않는다.
class ShootingFrame extends StatelessWidget {
  const ShootingFrame({
    required this.viewfinder,
    required this.onShoot,
    required this.onClose,
    super.key,
  });

  final Widget viewfinder;
  final VoidCallback? onShoot;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ShootingLayout(
      title: l10n.faultCameraTitle,
      backLabel: MaterialLocalizations.of(context).backButtonTooltip,
      onBack: onClose,
      viewfinder: viewfinder,
      shootLabel: l10n.cameraShoot,
      onShoot: onShoot,
      tip: l10n.faultCameraTip,
    );
  }
}
