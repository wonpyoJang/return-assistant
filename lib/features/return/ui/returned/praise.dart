import 'dart:math';

import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';

import '../labels.dart';

/// 잘 세운 이용자를 칭찬하고 무엇을 잘했는지 보인다.
class Praise extends StatefulWidget {
  const Praise({super.key});

  @override
  State<Praise> createState() => _PraiseState();
}

class _PraiseState extends State<Praise> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: Motion.praise);
  late final _ring = _part(0.15, 0.5, Curves.easeOutCubic);
  late final _face = _part(0.32, 0.62, Curves.easeOutBack);
  late final _smile = _part(0.5, 0.72, Curves.easeOut);
  late final _words = _part(0.4, 0.62, Curves.easeOut);
  late final _reasons = [
    for (final begin in [0.64, 0.73, 0.82])
      _part(begin, begin + 0.18, Curves.easeOut),
  ];

  Animation<double> _part(double begin, double end, Curve curve) =>
      _time.drive(CurveTween(curve: Interval(begin, end, curve: curve)));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 1;
    } else if (!_time.isCompleted) {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final window = MediaQuery.sizeOf(context);
    final short = isShortWindow(context);
    final beside = short && pinsActions(context);
    final (across, align) = beside
        ? (CrossAxisAlignment.start, TextAlign.start)
        : (CrossAxisAlignment.center, TextAlign.center);
    final face = SizedBox.square(
      dimension: short
          ? 64
          : isWideWindow(context) && window.height < 700
          ? 96
          : 132,
      child: FittedBox(
        child: CustomPaint(
          size: const Size.square(132),
          painter: _FacePainter(
            ring: _ring,
            face: _face,
            smile: _smile,
            track: DesignColors.infoGround.on(colors.brightness),
          ),
        ),
      ),
    );
    final words = _Rise(
      _words,
      child: Column(
        crossAxisAlignment: across,
        children: [
          WordText(
            l10n.praiseTitle,
            textAlign: align,
            // 가장 큰 제목이라 두 배만 되어도 본문보다 크다.
            textScaler: MediaQuery.textScalerOf(
              context,
            ).clamp(maxScaleFactor: 2),
            style: DesignText.display.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: Space.s4),
          WordText(
            l10n.praiseBody,
            textAlign: align,
            style: DesignText.body.copyWith(color: colors.onSurface),
          ),
        ],
      ),
    );
    return Column(
      children: [
        if (beside)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: Space.s16,
            children: [
              face,
              Flexible(child: words),
            ],
          )
        else ...[
          face,
          const SizedBox(height: Space.s16),
          words,
        ],
        // 낮은 창에서는 금액이 먼저라 그 아래에 따로 둔다.
        if (!short) ...[
          const SizedBox(height: Space.s16),
          PraiseReasons(_reasons),
        ],
      ],
    );
  }
}

/// 무엇을 잘했는지. [times]가 없으면 움직이지 않는다.
class PraiseReasons extends StatelessWidget {
  const PraiseReasons([this.times, Key? key]) : super(key: key);
  final List<Animation<double>>? times;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reasons = [
      l10n.praiseTactile,
      l10n.praiseCrosswalk,
      l10n.praiseUpright,
    ];
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Space.s8,
      runSpacing: Space.s8,
      children: [
        for (final (i, reason) in reasons.indexed)
          _Rise(times?[i] ?? kAlwaysCompleteAnimation, child: _Reason(reason)),
      ],
    );
  }
}

/// 조금 아래에서 올라오며 나타난다.
class _Rise extends StatelessWidget {
  const _Rise(this.time, {required this.child});
  final Animation<double> time;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: time,
    child: AnimatedBuilder(
      animation: time,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, 10 * (1 - time.value)),
        child: child,
      ),
      child: child,
    ),
  );
}

class _Reason extends StatelessWidget {
  const _Reason(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final ink = DesignColors.onInfoGround.on(brightness);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Space.s8,
        Space.s8,
        Space.s12,
        Space.s8,
      ),
      decoration: BoxDecoration(
        color: DesignColors.infoGround.on(brightness),
        borderRadius: BorderRadius.circular(Corner.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.s4,
        children: [
          Icon(
            Icons.check_rounded,
            size: growingIcon(context, Extent.iconSm),
            color: ink,
          ),
          Flexible(
            child: WordText(
              text,
              style: DesignText.bodySm.copyWith(
                color: ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 고리가 한 바퀴 채워지고 그 안에서 얼굴이 웃는다.
class _FacePainter extends CustomPainter {
  _FacePainter({
    required this.ring,
    required this.face,
    required this.smile,
    required this.track,
  }) : super(repaint: Listenable.merge([ring, face, smile]));

  final Animation<double> ring;
  final Animation<double> face;
  final Animation<double> smile;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    final round = Rect.fromCircle(center: center, radius: 60);
    canvas.drawOval(round, line..color = track);
    if (ring.value > 0) {
      line.color = DesignColors.pin;
      canvas.drawArc(round, -pi / 2, 2 * pi * ring.value, false, line);
    }
    if (face.value <= 0) return;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(face.value)
      ..drawCircle(Offset.zero, 46, Paint()..color = DesignColors.pin);
    final eye = Paint()..color = DesignColors.onCamera;
    canvas
      ..drawCircle(const Offset(-15, -7), 5, eye)
      ..drawCircle(const Offset(15, -7), 5, eye);
    if (smile.value > 0) {
      line
        ..color = DesignColors.onCamera
        ..strokeWidth = 6;
      final mouth = Rect.fromCircle(center: const Offset(0, 2), radius: 22);
      const from = pi * 0.85, sweep = -pi * 0.7;
      canvas.drawArc(mouth, from, sweep * smile.value, false, line);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FacePainter old) => track != old.track;
}
