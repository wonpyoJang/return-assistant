import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:return_assistant/core/theme.dart';

import '../../domain/value_object/verdict.dart';
import '../labels.dart';
import '../../../../design/tokens/shape.dart';
import '../../../../design/tokens/motion.dart';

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
    final texts = Theme.of(context).textTheme;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark,
      child: Material(
        color: NoticeColors.ground,
        elevation: 12,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(Corner.xl),
        ),
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 14,
              children: [
                MergeSemantics(
                  child: Semantics(
                    liveRegion: true,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          size: 28,
                          color: NoticeColors.ink,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 6,
                            children: [
                              Text(
                                l10n.issueTitle(issue),
                                style: texts.titleLarge?.copyWith(
                                  color: NoticeColors.ink,
                                ),
                              ),
                              Text(
                                l10n.issueLate(issue),
                                style: texts.bodyLarge?.copyWith(
                                  color: NoticeColors.ink,
                                  fontSize: 15,
                                  letterSpacing: 0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                FilledButton(
                  style: noticeButton.copyWith(
                    minimumSize: const WidgetStatePropertyAll(
                      Size.fromHeight(48),
                    ),
                  ),
                  onPressed: onClose,
                  child: Text(l10n.noticeSeen, textAlign: TextAlign.center),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
