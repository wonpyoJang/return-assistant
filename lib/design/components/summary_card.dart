import 'package:flutter/material.dart';

import '../tokens/shape.dart';

/// 보낸 내용이나 고른 것을 조용히 모아 보여 준다. 안에 카드를 또 넣지 않는다.
class SummaryCard extends StatelessWidget {
  const SummaryCard({required this.child, this.onTap, super.key});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(Corner.lg),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s20,
          vertical: Space.s16,
        ),
        child: child,
      ),
    ),
  );
}
