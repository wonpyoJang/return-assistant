@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/core/api_client.dart';
import 'package:return_assistant/features/return/application/use_case/check_parking.dart';
import 'package:return_assistant/features/return/application/use_case/submit_return.dart';
import 'package:return_assistant/features/return/infrastructure/server/judge_client.dart';

String _read(String file) => File('tool/judge/$file').readAsStringSync();

Duration _python(String file, String name, {int perSecond = 1}) {
  final found = RegExp('\\b$name ?= ?([\\d_.]+)').firstMatch(_read(file));
  expect(found, isNotNull, reason: '$file에서 $name을 찾지 못했다');
  final value = double.parse(found![1]!.replaceAll('_', ''));
  return Duration(milliseconds: (value * 1000 / perSecond).round());
}

/// 서로 맞물린 시간. 까닭은 docs/time-limits.md에 있다.
void main() {
  late Duration vercel;
  late Duration serverWait;
  setUp(() {
    final functions = (jsonDecode(_read('vercel.json')) as Map)['functions'];
    vercel = Duration(
      seconds: ((functions as Map)['api/*.py'] as Map)['maxDuration'] as int,
    );
    serverWait = _python('api/notice.py', 'WAIT_SECONDS');
  });

  test('늦은 답은 앱과 서버가 같은 때까지 기다린다', () {
    expect(JudgeClient.answerLimit, CheckParking.lateLimit);
    expect(CheckParking.judgeTimeout + serverWait, CheckParking.lateLimit);
    expect(
      _python('judge.py', 'timeout', perSecond: 1000),
      JudgeClient.answerLimit,
    );
  });

  test('기다려 주는 쪽이 일하는 쪽보다 먼저 끊지 않는다', () {
    expect(JudgeClient.noticeLimit, greaterThan(serverWait));
    expect(vercel, greaterThan(JudgeClient.noticeLimit));
    expect(
      SubmitReturn.sendLimit,
      greaterThanOrEqualTo(ApiClient.defaultLimit),
    );
  });

  test('늦은 답을 세는 기준이 앱과 같다', () {
    for (final file in ['testset.py', 'score.py']) {
      expect(_python(file, 'APP_TIMEOUT'), CheckParking.judgeTimeout);
    }
  });
}
