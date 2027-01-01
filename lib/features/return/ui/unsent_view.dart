import 'package:flutter/material.dart';
import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/design/design.dart';

import '../application/state/return_state.dart';
import 'help_number.dart';
import 'labels.dart';

/// 반납이 아직 끝나지 않았을 때 까닭, 할 일, 요금을 알린다. 서버가 받기
/// 전이므로 가도 된다고 말하지 않는다.
class UnsentView extends StatelessWidget {
  const UnsentView({required this.state, required this.onSend, super.key});
  final Unsent state;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final going = state.resend == Resend.going;
    final (icon, title, body) = switch (_Cause.of(state.failure)) {
      null => (
        Icons.cloud_outlined,
        l10n.unsentResumedTitle,
        state.draft.hasPhoto
            ? l10n.unsentResumedBody
            : l10n.unsentResumedNoPhoto,
      ),
      _Cause.offline => (
        Icons.cloud_off,
        l10n.unsentTitle,
        l10n.unsentOfflineBody,
      ),
      _Cause.wifi => (Icons.wifi, l10n.unsentTitle, l10n.unsentWifiBody),
      _Cause.server => (
        Icons.cloud_outlined,
        l10n.unsentTitle,
        l10n.unsentServerBody,
      ),
      _Cause.refused => (
        Icons.support_agent,
        l10n.unsentTitle,
        l10n.unsentRefusedBody,
      ),
    };
    return OutcomeLayout(
      centered: true,
      picture: Icon(icon),
      title: title,
      body: body,
      details: SummaryCard(
        child: Column(
          spacing: Space.s12,
          children: [
            _Fact(
              l10n.unsentFare,
              l10n.unsentFareUntil(state.draft.pressedAt.toLocal()),
            ),
            _Fact(
              l10n.unsentPhoto,
              state.draft.hasPhoto
                  ? l10n.unsentPhotoKept
                  : l10n.unsentPhotoNone,
            ),
            if (state.needsHelp)
              _Fact(
                l10n.helpNumber,
                '${state.draft.returnId.substring(0, 8)}…',
              ),
          ],
        ),
      ),
      actions: [
        _Result(state.resend == Resend.failed ? l10n.unsentAgainFailed : null),
        if (state.needsHelp) HelpNumber(state.draft),
        MainButton(
          going ? l10n.unsentGoing : l10n.sendNowButton,
          busy: going,
          onPressed: onSend,
        ),
      ],
    );
  }
}

/// 이용자가 할 일이 달라지는 만큼만 나눈 까닭.
enum _Cause {
  offline,
  wifi,
  server,
  refused;

  static _Cause? of(Failure? failure) => switch (failure) {
    null => null,
    Failure.unreachable || Failure.disconnected || Failure.closed => offline,
    // 로그인해야 하는 와이파이는 우리 서버인 척 엉뚱한 답을 준다.
    Failure.insecure || Failure.unreadable => wifi,
    Failure.timedOut ||
    Failure.failing ||
    Failure.inProgress ||
    Failure.noPhoto => server,
    Failure.denied || Failure.conflict => refused,
  };
}

class _Fact extends StatelessWidget {
  const _Fact(this.name, this.value);
  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: EndsRow(
      start: WordText(
        name,
        style: DesignText.bodySm.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      end: WordText(value, style: DesignText.titleSm),
    ),
  );
}

/// 누른 결과 한 줄. 생겼다 사라져도 위의 글이 움직이지 않게 자리를 남긴다.
class _Result extends StatelessWidget {
  const _Result(this.text);
  final String? text;

  @override
  Widget build(BuildContext context) {
    final text = this.text;
    if (text == null && isLargeText(context)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s16),
      child: Semantics(
        liveRegion: text != null,
        child: WordText(
          text ?? '',
          textAlign: TextAlign.center,
          style: DesignText.bodySm,
        ),
      ),
    );
  }
}
