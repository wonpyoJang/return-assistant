import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app/demo_page.dart';
import 'app/router.dart';
import 'core/theme.dart';
import 'features/return/ui/labels.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ReturnAssistantApp(router: appRouter(ride: (_) => const DemoPage())));
}

class ReturnAssistantApp extends StatelessWidget {
  const ReturnAssistantApp({required this.router, super.key});
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      routerConfig: router,
    );
  }
}
