import 'package:flutter/material.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/value_object/verdict.dart';
import '../labels.dart';
import '../../../../design/tokens/shape.dart';

/// 배너를 닫은 뒤에도 무엇을 옮길지 볼 수 있게 AI 결과 자리에 남긴다.
class LateCard extends StatelessWidget {
  const LateCard(this.issue, {super.key});
  final ParkingIssue issue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      decoration: BoxDecoration(
        color: NoticeColors.ground,
        borderRadius: BorderRadius.circular(Corner.lg),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: NoticeColors.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Row(
              spacing: 6,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: NoticeColors.ink,
                ),
                Expanded(
                  child: Text(
                    l10n.noticeLate,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              l10n.issueTitle(issue),
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 2),
              style: const TextStyle(
                fontSize: 23,
                height: 1.35,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              l10n.issueLate(issue),
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
