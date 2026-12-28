import 'package:flutter/material.dart';

import '../domain/late_notice.dart';
import '../domain/parking_judge.dart';

/// 휴대폰 알림을 흉내 낸 웹 데모용 배너.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner(this.issue, {required this.onClose, super.key});
  final ParkingIssue issue;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Material(
        color: const Color(0xFFF4F6F5),
        elevation: 6,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          title: Text(
            issue.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(lateNoticeBody(issue)),
          trailing: IconButton(
            tooltip: '알림 닫기',
            onPressed: onClose,
            icon: const Icon(Icons.close, size: 20),
          ),
        ),
      ),
    );
  }
}
