import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';

/// 그리지 못한 자리를 대신한다. 화면 전체일 수도, 아주 작은 칸일 수도 있다.
/// 테마나 문구가 준비되기 전에도 떠야 해서 위에 있는 위젯에 기대지 않는다.
class BrokenPart extends StatelessWidget {
  const BrokenPart({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = lookupAppLocalizations(
      basicLocaleListResolution(
        View.of(context).platformDispatcher.locales,
        AppLocalizations.supportedLocales,
      ),
    );
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      // 비어 있던 자리를 다 채워야 둘레의 배치가 흐트러지지 않는다.
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            width: 280,
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.partBroken,
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ),
      ),
    );
  }
}
