import 'package:flutter/material.dart';
import 'package:return_assistant/design/components/notice.dart';
import 'package:return_assistant/design/tokens/motion.dart';

import '../../domain/value_object/verdict.dart';
import '../labels.dart';

/// 늦은 답이 오면 화면 위에 배너를 띄운다. 이용자가 닫을 때까지 남는다.
/// [builder]에는 닫은 뒤에만 문제를 넘긴다. 같은 말이 겹쳐 보이지 않게 한다.
class NoticeOverlay extends StatefulWidget {
  const NoticeOverlay({required this.issue, required this.builder, super.key});
  final ParkingIssue? issue;
  final Widget Function(ParkingIssue? seenIssue) builder;

  @override
  State<NoticeOverlay> createState() => _NoticeOverlayState();
}

class _NoticeOverlayState extends State<NoticeOverlay> {
  late bool _open = widget.issue != null;

  @override
  void didUpdateWidget(NoticeOverlay old) {
    super.didUpdateWidget(old);
    if (old.issue != widget.issue) _open = widget.issue != null;
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.builder(_open ? null : widget.issue),
        if (widget.issue case final issue? when _open)
          Align(
            alignment: Alignment.topCenter,
            child: _SlideDown(
              child: NoticeBanner(
                issue,
                onClose: () => setState(() => _open = false),
              ),
            ),
          ),
      ],
    );
  }
}

class _SlideDown extends StatelessWidget {
  const _SlideDown({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween(begin: -1.0, end: 0.0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Motion.drop,
      curve: Curves.easeOutCubic,
      builder: (context, y, child) =>
          FractionalTranslation(translation: Offset(0, y), child: child),
      child: child,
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
    return TopNotice(
      title: l10n.issueTitle(issue),
      body: l10n.issueLate(issue),
      button: l10n.noticeSeen,
      onPressed: onClose,
    );
  }
}
