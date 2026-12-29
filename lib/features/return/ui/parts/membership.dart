import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../labels.dart';

class MembershipBadge extends StatelessWidget {
  const MembershipBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(right: 8),
      decoration: const ShapeDecoration(
        color: HostColors.badge,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 8.5,
            backgroundColor: HostColors.membership,
            child: Icon(Icons.add, size: 13, color: Colors.white),
          ),
          const SizedBox(width: 4),
          Text(
            AppLocalizations.of(context).membershipName,
            style: const TextStyle(
              color: HostColors.onBadge,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// 이름 옆에 멤버십 표시를 붙인다.
class DiscountLabel extends StatelessWidget {
  const DiscountLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        Text(
          text,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const MembershipBadge(),
      ],
    );
  }
}

TextStyle discountStyle(BuildContext context) => TextStyle(
  color: switch (Theme.of(context).brightness) {
    Brightness.light => HostColors.discountOnLight,
    Brightness.dark => HostColors.membership,
  },
  fontSize: 16,
  fontWeight: FontWeight.w600,
);
