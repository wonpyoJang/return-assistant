import 'package:flutter/material.dart';

import '../domain/parking_judge.dart';
import '../l10n/labels.dart';

/// 휴대폰 알림을 흉내 낸 웹 데모용 배너.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner(this.issue, {required this.onClose, super.key});
  final ParkingIssue issue;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        elevation: 6,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          title: Text(
            l10n.issueTitle(issue),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(l10n.issueLate(issue)),
          trailing: IconButton(
            tooltip: l10n.noticeClose,
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 20),
          ),
        ),
      ),
    );
  }
}
