import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../core/error_log.dart';
import 'broken_part.dart';

/// 아무도 잡지 않은 오류를 한곳에서 받아 남기고 앱은 이어 간다.
/// `runApp`보다 먼저 부른다.
///
/// Dart의 오류만 받는다. 네이티브 코드의 크래시나 메모리 부족으로 꺼지는
/// 것은 여기까지 오지 않는다.
void catchErrors(ErrorLog log, {bool hideDetails = !kDebugMode}) {
  // 그리기, 배치, 누르기처럼 Flutter가 부른 코드에서 난 오류.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (details.silent) return;
    unawaited(log.add(details.exception, details.stack, from: 'ui'));
  };
  // 그 밖의 오류. 기본 존의 것이 모두 여기로 와서 runZonedGuarded가 필요 없다.
  PlatformDispatcher.instance.onError = (error, stack) {
    FlutterError.presentError(
      FlutterErrorDetails(exception: error, stack: stack, library: 'async'),
    );
    unawaited(log.add(error, stack, from: 'async'));
    return true;
  };
  // 개발할 때는 Flutter의 빨간 화면이 까닭을 더 잘 보여 준다.
  if (hideDetails) ErrorWidget.builder = (_) => const BrokenPart();
}
