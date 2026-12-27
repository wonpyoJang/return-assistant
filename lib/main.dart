import 'package:flutter/material.dart';

import 'ui/demo_page.dart';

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
      title: 'AI 반납 도우미',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0B6E4F),
          primary: const Color(0xFF0B6E4F),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
      home: home,
    );
  }
}
