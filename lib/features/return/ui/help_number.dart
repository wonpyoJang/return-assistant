import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:return_assistant/design/design.dart';

import '../domain/entity/return_draft.dart';
import 'labels.dart';

/// 고객센터가 이 반납을 찾을 수 있게 반납 번호와 누른 시각을 복사한다.
class HelpNumber extends StatefulWidget {
  const HelpNumber(this.draft, {super.key});
  final ReturnDraft draft;

  @override
  State<HelpNumber> createState() => _HelpNumberState();
}

class _HelpNumberState extends State<HelpNumber> {
  bool? _copied;

  Future<void> _copy() async {
    final pressedAt = widget.draft.pressedAt.toLocal();
    final text = AppLocalizations.of(
      context,
    ).helpCopyText(widget.draft.returnId, pressedAt, pressedAt);
    var copied = true;
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      copied = false;
    }
    if (mounted) setState(() => _copied = copied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        WordText(
          l10n.helpBody,
          textAlign: TextAlign.center,
          style: DesignText.bodySm,
        ),
        Semantics(
          liveRegion: _copied != null,
          child: QuietButton(switch (_copied) {
            null => l10n.helpCopy,
            true => l10n.helpCopied,
            false => l10n.helpCopyFailed,
          }, onPressed: _copy),
        ),
      ],
    );
  }
}
