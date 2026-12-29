import 'package:flutter/material.dart';

import 'app/demo_page.dart';
import 'l10n/labels.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ReturnAssistantApp());
}

class ReturnAssistantApp extends StatelessWidget {
  const ReturnAssistantApp({this.home = const DemoPage(), super.key});
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      home: home,
    );
  }
}
