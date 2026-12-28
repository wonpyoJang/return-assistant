import 'package:flutter/material.dart';

import '../domain/parking_judge.dart';
import '../l10n/labels.dart';

/// [child] 위쪽에 늦은 답을 띄운다. 이용자가 닫을 때까지 남는다.
class NoticeOverlay extends StatelessWidget {
  const NoticeOverlay({required this.notice, required this.child, super.key});
  final ValueNotifier<ParkingIssue?> notice;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        ValueListenableBuilder(
          valueListenable: notice,
          builder: (context, issue, _) => issue == null
              ? const SizedBox.shrink()
              : Align(
                  alignment: Alignment.topCenter,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: NoticeBanner(
                      issue,
                      onClose: () => notice.value = null,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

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
