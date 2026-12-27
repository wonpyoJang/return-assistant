import 'package:flutter/material.dart';

import 'data/mac_judge.dart';
import 'main.dart';
import 'ui/phone_page.dart';

/// 주소에는 비밀 글자가 들어 있어 빌드할 때 넘긴다.
const _judgeUrl = String.fromEnvironment('JUDGE_URL');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (_judgeUrl.isEmpty) throw StateError('JUDGE_URL을 넘겨야 한다');
  runApp(
    ReturnAssistantApp(home: PhonePage(judge: MacJudge(Uri.parse(_judgeUrl)))),
  );
}
