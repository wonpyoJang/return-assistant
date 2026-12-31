import 'package:flutter/material.dart';

import 'app/design_page.dart';
import 'core/theme.dart';
import 'l10n/generated/app_localizations.dart';

/// 앱에 넣지 않고 디자인 컴포넌트만 모아 보는 웹 화면의 진입점.
void main() => runApp(const DesignApp());

class DesignApp extends StatelessWidget {
  const DesignApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).designTitle,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    debugShowCheckedModeBanner: false,
    theme: appTheme(Brightness.light),
    home: const DesignPage(),
  );
}
