import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';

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
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonGround on;

  /// 배너처럼 좁은 곳에서 낮게 그린다.
  final bool compact;

  /// 글자가 바뀌면 화면 읽기가 바로 읽는다.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final (ground, ink) = switch (on) {
      ButtonGround.surface => (null, null),
      ButtonGround.warning => (DesignColors.onWarning, DesignColors.onToast),
      ButtonGround.camera => (DesignColors.onCamera, DesignColors.camera),
    };
    final text = Text(label, textAlign: TextAlign.center);
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: ground,
        foregroundColor: ink,
        minimumSize: Size.fromHeight(compact ? Extent.touch : Extent.button),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s24,
          vertical: Space.s8,
        ),
        textStyle: DesignText.titleSm,
      ),
      onPressed: onPressed,
      child: live ? Semantics(liveRegion: true, child: text) : text,
    );
  }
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
    child: Text(label, textAlign: TextAlign.center),
  );
}
