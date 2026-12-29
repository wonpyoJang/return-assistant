import 'package:flutter/material.dart';
import 'package:return_assistant/features/return/ui/labels.dart';

Widget koreanApp(Widget home) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
