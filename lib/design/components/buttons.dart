import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'large_text.dart';
import 'word_text.dart';

/// 버튼이 놓인 바탕. 노란 바탕과 카메라 위에서는 밝기와 상관없이 색이 같다.
enum ButtonGround { surface, warning, camera }

/// 화면에서 가장 중요한 일 하나를 맡는다.
class MainButton extends StatelessWidget {
  const MainButton(
    this.label, {
    required this.onPressed,
    this.on = ButtonGround.surface,
    this.compact = false,
    this.live = false,
    this.busy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonGround on;

  /// 배너처럼 좁은 곳에서 낮게 그린다.
  final bool compact;

  /// 글자가 바뀌면 화면 읽기가 바로 읽는다.
  final bool live;

  /// 누른 일을 하는 중이라 다시 눌리지 않는다. 바뀐 글자는 화면 읽기가 읽는다.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final (ground, ink) = switch (on) {
      ButtonGround.surface => (null, null),
      ButtonGround.warning => (DesignColors.onWarning, DesignColors.onToast),
      ButtonGround.camera => (DesignColors.onCamera, DesignColors.camera),
    };
    final colors = Theme.of(context).colorScheme;
    final text = _ButtonWords(label, style: DesignText.titleSm);
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: ground,
        foregroundColor: ink,
        disabledBackgroundColor: busy ? colors.surfaceContainerLow : null,
        disabledForegroundColor: busy ? colors.onSurface : null,
        minimumSize: Size.fromHeight(compact ? Extent.touch : Extent.button),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s24,
          vertical: Space.s8,
        ),
        textStyle: DesignText.titleSm,
      ),
      onPressed: busy ? null : onPressed,
      child: live || busy
          ? Semantics(liveRegion: true, child: busy ? _Busy(child: text) : text)
          : text,
    );
  }
}

class _Busy extends StatelessWidget {
  const _Busy({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: Space.s12,
    children: [
      ExcludeSemantics(
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            value: MediaQuery.disableAnimationsOf(context) ? 0.75 : null,
          ),
        ),
      ),
      Flexible(child: child),
    ],
  );
}

/// 덜 중요한 일을 글자로만 둔다.
class QuietButton extends StatelessWidget {
  const QuietButton(
    this.label, {
    required this.onPressed,
    this.on = ButtonGround.surface,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonGround on;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: switch (on) {
        ButtonGround.surface => null,
        ButtonGround.warning => DesignColors.onWarning,
        ButtonGround.camera => DesignColors.onCamera,
      },
    ),
    onPressed: onPressed,
    child: _ButtonWords(label, style: DesignText.label),
  );
}

/// 글자와 함께 커지되, 버튼이 안내를 밀어내지 않게 두 줄에 담길 만큼만 커진다.
/// 너비를 재므로 큰 글자에서는 `IntrinsicHeight` 안에 두지 못한다.
class _ButtonWords extends StatelessWidget {
  const _ButtonWords(this.label, {required this.style});
  final String label;

  /// 자리를 잴 때만 쓴다. 색과 모양은 버튼에서 받는다.
  final TextStyle style;

  static const _height = 1.25;

  @override
  Widget build(BuildContext context) {
    if (!isLargeText(context)) return Text(label, textAlign: TextAlign.center);
    return LayoutBuilder(
      builder: (context, box) => WordText(
        label,
        // 두 줄이 되어도 안내에 자리를 남긴다.
        style: const TextStyle(height: _height),
        textAlign: TextAlign.center,
        textScaler: _scaler(context, box.maxWidth),
      ),
    );
  }

  TextScaler _scaler(BuildContext context, double width) {
    final wanted = MediaQuery.textScalerOf(context);
    final words = TextPainter(
      text: TextSpan(
        text: keepWords(context, label),
        style: style.copyWith(height: _height),
      ),
      textDirection: Directionality.of(context),
    );
    var scaler = wanted;
    for (var most = 3.0; most >= 1.5; most -= 0.25) {
      words
        ..textScaler = scaler
        ..layout(maxWidth: width);
      if (words.computeLineMetrics().length <= 2) break;
      scaler = wanted.clamp(maxScaleFactor: most);
    }
    words.dispose();
    return scaler;
  }
}
