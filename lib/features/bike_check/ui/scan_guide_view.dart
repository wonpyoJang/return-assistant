import 'package:flutter/material.dart';
import 'package:return_assistant/design/layouts/outcome_layout.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

/// 앱 안에는 QR을 읽는 화면이 없어 휴대폰의 카메라를 쓰게 한다.
class ScanGuideView extends StatelessWidget {
  const ScanGuideView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: OutcomeLayout(
        picture: const Icon(Icons.qr_code_2),
        title: l10n.scanTitle,
        body: l10n.scanBody,
      ),
    );
  }
}
