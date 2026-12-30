import 'package:flutter/material.dart';
import 'package:return_assistant/core/pictures.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../../application/state/return_state.dart';
import '../labels.dart';
import '../parts/busy_pictures.dart';
import 'praise.dart';

/// AI가 사진을 보고 낸 답. 늦은 답이 오면 이 자리에서 바뀐다.
class ParkingAnswer extends StatelessWidget {
  const ParkingAnswer(this.state, {super.key});
  final Returned state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      // 답이 바뀌어도 아래의 요금이 움직이지 않게 한다.
      constraints: const BoxConstraints(minHeight: 312),
      child: Center(
        child: switch (state) {
          Returned(waiting: true, :final mayNotify) => _Plain(
            picture: const LookingPicture(),
            title: l10n.waitingTitle,
            note: mayNotify ? const _MayNotify() : null,
          ),
          Returned(:final review?) => _Plain(
            picture: const ReviewBike(),
            title: l10n.reviewTitle,
            why: l10n.reviewReason(review),
          ),
          _ => const Praise(),
        },
      ),
    );
  }
}

class _Plain extends StatelessWidget {
  const _Plain({
    required this.picture,
    required this.title,
    this.why,
    this.note,
  });
  final Widget picture;
  final String title;
  final String? why;
  final Widget? note;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        picture,
        const SizedBox(height: Space.s16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: DesignText.titleLg.copyWith(color: colors.onSurface),
        ),
        const SizedBox(height: Space.s4),
        Text(
          AppLocalizations.of(context).mayLeave,
          textAlign: TextAlign.center,
          style: DesignText.body.copyWith(color: colors.onSurface),
        ),
        if (why case final why?) ...[
          const SizedBox(height: Space.s8),
          Text(
            why,
            textAlign: TextAlign.center,
            style: DesignText.bodySm.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
        if (note case final note?) ...[const SizedBox(height: Space.s16), note],
      ],
    );
  }
}

class _MayNotify extends StatelessWidget {
  const _MayNotify();

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(Corner.sm),
      ),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.notifications_active, color: DesignColors.warning),
          Expanded(
            child: Text(
              AppLocalizations.of(context).returnedMayNotify,
              style: texts.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
