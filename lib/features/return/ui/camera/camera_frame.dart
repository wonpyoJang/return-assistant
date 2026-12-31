import 'package:flutter/material.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/components/large_text.dart';
import 'package:return_assistant/design/layouts/shooting_layout.dart';

import '../labels.dart';
import 'camera_guide.dart';

class CameraFrame extends StatelessWidget {
  const CameraFrame({
    required this.viewfinder,
    required this.secondsLeft,
    required this.onShoot,
    required this.onCloseGuide,
    required this.onCancel,
    this.covered = false,
    super.key,
  });

  final Widget viewfinder;

  /// 없으면 아직 안내를 읽는 중이라 시간을 세지 않는다.
  final int? secondsLeft;
  final VoidCallback? onShoot;
  final VoidCallback onCloseGuide;
  final VoidCallback onCancel;

  /// 팝업 뒤에 깔려 있어 안내도 시간도 보이지 않는다.
  final bool covered;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final guiding = secondsLeft == null && !covered;
    return ColoredBox(
      color: DesignColors.camera,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: guiding,
            child: ExcludeSemantics(
              excluding: guiding,
              child: ShootingLayout(
                title: l10n.cameraTitle,
                backLabel: l10n.keepRidingButton,
                onBack: onCancel,
                viewfinder: viewfinder,
                timeLeft: switch (secondsLeft) {
                  null => null,
                  final seconds => l10n.cameraSecondsLeft(seconds),
                },
                sides: (Icons.sync, Icons.flashlight_off_outlined),
                shootLabel: l10n.cameraShoot,
                onShoot: onShoot,
                // 20초 안에 스크롤해 읽지 않게 꼭 필요한 말만 남긴다.
                tip: isLargeText(context)
                    ? l10n.cameraTipShort
                    : l10n.cameraTip,
                tipBadge: 'TIP!',
              ),
            ),
          ),
          if (guiding) CameraGuide(onClose: onCloseGuide, onCancel: onCancel),
        ],
      ),
    );
  }
}
