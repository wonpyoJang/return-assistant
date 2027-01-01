import 'dart:async';

import 'package:flutter/material.dart';
import 'package:return_assistant/design/design.dart';

import 'labels.dart';
import 'parts/busy_pictures.dart';

/// 반납을 보내는 동안의 화면. 오래 걸릴 때만 요금이 늘지 않는다고 알린다.
class SendingView extends StatefulWidget {
  const SendingView({super.key});

  static const slowAfter = Duration(seconds: 3);

  @override
  State<SendingView> createState() => _SendingViewState();
}

class _SendingViewState extends State<SendingView> {
  late final Timer _timer;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(SendingView.slowAfter, () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return WaitingLayout(
      picture: const SendingPicture(),
      title: l10n.sendingTitle,
      body: l10n.sendingSlowBody,
      showsBody: _slow,
    );
  }
}
