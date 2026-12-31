import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/shape.dart';
import '../tokens/type.dart';
import 'ends_row.dart';
import 'large_text.dart';
import 'small_badge.dart';
import 'word_text.dart';

enum AmountKind { plain, discount, total }

/// 왼쪽에 이름, 오른쪽에 금액을 둔다.
class AmountRow extends StatelessWidget {
  const AmountRow(
    this.name,
    this.amount, {
    this.kind = AmountKind.plain,
    this.membership,
    this.arrow = false,
    super.key,
  });

  final String name;
  final String amount;
  final AmountKind kind;

  /// 이름 옆에 붙이는 멤버십의 이름.
  final String? membership;

  /// 원본처럼 화살표를 붙이지만 눌리지는 않는다.
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :brightness) = Theme.of(context);
    final nameText = WordText(
      name,
      style: kind == AmountKind.total
          ? DesignText.titleSm
          : DesignText.bodySm.copyWith(color: colors.onSurfaceVariant),
    );
    final amountText = WordText(
      amount,
      style: switch (kind) {
        AmountKind.plain => DesignText.body.copyWith(height: 1.2),
        AmountKind.discount => DesignText.titleSm.copyWith(
          height: 1.2,
          color: DesignColors.discount.on(brightness),
        ),
        AmountKind.total => DesignText.titleMd,
      },
    );
    // 금액은 두 줄로 끊기면 잘못 읽는다. 자리가 모자라면 조금 줄인다.
    final whole = isLargeText(context)
        ? FittedBox(fit: BoxFit.scaleDown, child: amountText)
        : amountText;
    return EndsRow(
      start: switch (membership) {
        null => nameText,
        final membership => Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.s8,
          children: [
            nameText,
            SmallBadge(membership, look: BadgeLook.member),
          ],
        ),
      },
      end: arrow
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: Space.s4,
              children: [
                Flexible(child: whole),
                Icon(
                  Icons.chevron_right,
                  size: growingIcon(context, Extent.iconSm),
                  color: colors.outline,
                ),
              ],
            )
          : whole,
    );
  }
}
