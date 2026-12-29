import 'package:flutter/material.dart';

import 'app/phone_page.dart';
import 'data/api_client.dart';
import 'data/server_judge.dart';
import 'main.dart';

/// 저장소에 남지 않게 빌드할 때 넘긴다. 비밀 글자는 앱 파일에서 꺼낼 수
/// 있으므로 혼자 시험하는 앱에만 쓴다.
const _url = String.fromEnvironment('JUDGE_URL');
const _token = String.fromEnvironment('JUDGE_TOKEN');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!_url.startsWith('https://') || _token.isEmpty) {
    throw StateError('JUDGE_URL(https)과 JUDGE_TOKEN을 넘겨야 한다');
  }
  final judge = ServerJudge(ApiClient(Uri.parse(_url), token: _token));
  runApp(ReturnAssistantApp(home: PhonePage(judge: judge)));
}
