import 'package:flutter/material.dart';
import 'package:return_assistant/l10n/labels.dart';

Widget koreanApp(Widget home) => MaterialApp(
  locale: const Locale('ko'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
