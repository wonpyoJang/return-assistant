import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import 'labels.dart';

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
    final guiding = secondsLeft == null && !covered;
    return ColoredBox(
      color: CameraColors.backdrop,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: guiding,
            child: ExcludeSemantics(
              excluding: guiding,
              child: _camera(context),
            ),
          ),
          if (guiding) _Guide(onClose: onCloseGuide, onCancel: onCancel),
        ],
      ),
    );
  }

  Widget _camera(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final textScaler = _cameraScaler(context);
    return LayoutBuilder(
      builder: (context, box) => Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l10n.keepRidingButton,
                color: CameraColors.onBackdrop,
                onPressed: onCancel,
                icon: const Icon(Icons.arrow_back_ios_new, size: 18),
              ),
              Expanded(
                child: Text(
                  l10n.cameraTitle,
                  textAlign: TextAlign.center,
                  textScaler: textScaler,
                  style: texts.titleMedium?.copyWith(
                    color: CameraColors.onBackdrop,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  viewfinder,
                  if (secondsLeft case final seconds?)
                    Align(
                      alignment: Alignment.topCenter,
                      child: _TimeLeft(seconds, textScaler),
                    ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 32),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const _SideButton(Icons.sync),
                          _Shutter(onPressed: onShoot),
                          const _SideButton(Icons.flashlight_off_outlined),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight / 4),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              child: Row(
                children: [
                  const _Tip(
                    color: CameraColors.tip,
                    textColor: CameraColors.onBackdrop,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      l10n.cameraTip,
                      textScaler: textScaler,
                      style: texts.bodyMedium?.copyWith(
                        color: CameraColors.onBackdrop,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 카메라 화면을 글자가 다 덮지 않게 한다.
TextScaler _cameraScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2);

class _Guide extends StatelessWidget {
  const _Guide({required this.onClose, required this.onCancel});
  final VoidCallback onClose;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final textScaler = _cameraScaler(context);
    return ColoredBox(
      color: CameraColors.scrim,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 44, 24, 32),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        children: [
                          const _Tip(
                            color: CameraColors.chip,
                            textColor: CameraColors.onChip,
                          ),
                          const SizedBox(height: 14),
                          Semantics(
                            liveRegion: true,
                            child: Text.rich(
                              TextSpan(
                                text: '${l10n.guideTitle}\n',
                                children: [
                                  TextSpan(
                                    text: l10n.guideBody,
                                    style: texts.bodyMedium?.copyWith(
                                      color: CameraColors.onBackdrop,
                                      height: 1.6,
                                    ),
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                              textScaler: textScaler,
                              style: texts.titleLarge?.copyWith(
                                color: CameraColors.onBackdrop,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Expanded(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 42),
                              child: CustomPaint(
                                painter: _CornersPainter(),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: CameraColors.onBackdrop,
              ),
              onPressed: onCancel,
              child: Text(l10n.keepRidingButton, textScaler: textScaler),
            ),
            const SizedBox(height: 16),
            IconButton(
              tooltip: l10n.guideButton,
              style: IconButton.styleFrom(
                fixedSize: const Size.square(56),
                backgroundColor: CameraColors.close,
                foregroundColor: CameraColors.onBackdrop,
              ),
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 26),
            ),
          ],
        ),
      ),
    );
  }
}

/// 자전거를 어디에 맞출지 보여 주는 네 모서리.
class _CornersPainter extends CustomPainter {
  const _CornersPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const arm = 36.0;
    if (size.height < arm * 2) return;
    final paint = Paint()
      ..color = CameraColors.onBackdrop
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 7;
    final corner = Path()
      ..moveTo(0, arm)
      ..lineTo(0, 22)
      ..arcToPoint(const Offset(22, 0), radius: const Radius.circular(22))
      ..lineTo(arm, 0);
    for (final (x, y) in [(1.0, 1.0), (-1.0, 1.0), (1.0, -1.0), (-1.0, -1.0)]) {
      canvas
        ..save()
        ..translate(x > 0 ? 0 : size.width, y > 0 ? 0 : size.height)
        ..scale(x, y)
        ..drawPath(corner, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => false;
}

class _Tip extends StatelessWidget {
  const _Tip({required this.color, required this.textColor});
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
      child: Text(
        'TIP!',
        textScaler: TextScaler.noScaling,
        style: TextStyle(color: textColor, fontSize: 12),
      ),
    );
  }
}

class _TimeLeft extends StatelessWidget {
  const _TimeLeft(this.seconds, this.textScaler);
  final int seconds;
  final TextScaler textScaler;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      decoration: const ShapeDecoration(
        color: CameraColors.chip,
        shape: StadiumBorder(),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            const WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(Icons.timer, size: 20, color: HostColors.bolt),
              ),
            ),
            TextSpan(
              text: AppLocalizations.of(context).cameraSecondsLeft(seconds),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        textScaler: textScaler,
        style: const TextStyle(
          color: CameraColors.onChip,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// 모양만 있다. 누를 수 없으므로 스크린 리더도 읽지 않는다.
class _SideButton extends StatelessWidget {
  const _SideButton(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CameraColors.side,
          border: Border.all(color: CameraColors.onBackdrop),
        ),
        child: Icon(icon, size: 22, color: CameraColors.onBackdrop),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: CameraColors.onBackdrop, width: 3),
      ),
      child: IconButton(
        tooltip: AppLocalizations.of(context).cameraShoot,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(60),
          backgroundColor: CameraColors.onBackdrop,
          disabledBackgroundColor: CameraColors.shutterOff,
        ),
        onPressed: onPressed,
        icon: const SizedBox.shrink(),
      ),
    );
  }
}
