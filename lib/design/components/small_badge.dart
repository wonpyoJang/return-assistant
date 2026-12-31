import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'large_text.dart';

enum BadgeLook { member, plain, tip, brightTip, time }

/// 이름이나 상태를 짧게 붙이는 표시. 누를 수 없다.
class SmallBadge extends StatelessWidget {
  const SmallBadge(this.text, {this.look = BadgeLook.plain, super.key});
  final String text;
  final BadgeLook look;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (ground, ink) = switch (look) {
      BadgeLook.member => (
        DesignColors.memberGround,
        DesignColors.onMemberGround,
      ),
      BadgeLook.plain => (colors.surfaceContainerLow, colors.onSurface),
      BadgeLook.tip => (DesignColors.cameraTip, DesignColors.onCamera),
      BadgeLook.brightTip ||
      BadgeLook.time => (DesignColors.cameraChip, DesignColors.onWarning),
    };
    final isTip = look == BadgeLook.tip || look == BadgeLook.brightTip;
    final style = switch (look) {
      BadgeLook.time => DesignText.label,
      _ when isTip => DesignText.caption,
      _ => DesignText.caption.copyWith(fontWeight: FontWeight.w600),
    };
    return Container(
      padding: switch (look) {
        BadgeLook.member => const EdgeInsets.only(right: Space.s8),
        BadgeLook.time => const EdgeInsets.symmetric(
          horizontal: Space.s16,
          vertical: Space.s8,
        ),
        _ => const EdgeInsets.symmetric(
          horizontal: Space.s12,
          vertical: Space.s4,
        ),
      },
      decoration: ShapeDecoration(color: ground, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: Space.s4,
        children: [
          if (look == BadgeLook.member) const _Plus(),
          if (look == BadgeLook.time)
            Icon(
              Icons.timer,
              size: growingIcon(context, 20),
              color: DesignColors.warning,
            ),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              textScaler: isTip ? TextScaler.noScaling : null,
              style: style.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _Plus extends StatelessWidget {
  const _Plus();

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: growingIcon(context, 9),
    backgroundColor: DesignColors.member,
    child: Icon(
      Icons.add,
      size: growingIcon(context, 13),
      color: DesignColors.onToast,
    ),
  );
}
