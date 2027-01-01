import 'dart:math';

import 'package:clock/clock.dart';

import 'prefs_client.dart';
import 'result.dart';

typedef ErrorEntry = Map<String, dynamic>;

/// 예상하지 못한 오류를 휴대폰에 남긴다. 배포한 앱에서도 남는다.
///
/// 오류의 글에는 주소나 저장한 값이 섞일 수 있어 종류와 스택만 적는다.
class ErrorLog {
  ErrorLog(this._prefs);

  static const key = 'errors';

  /// 이보다 많으면 오래된 것부터 버린다.
  static const keep = 20;

  /// 스택의 앞부분에 디버그 정보와 맞춰 볼 빌드 번호가 있다.
  static const maxStack = 4000;

  final PrefsClient _prefs;
  final _seen = <String>{};
  Future<void> _last = Future.value();

  /// 그릴 때마다 나는 오류가 저장소를 채우지 않게, 앱을 켠 동안 같은 곳의
  /// 같은 오류는 한 번만 남긴다.
  Future<void> add(Object error, StackTrace? stack, {required String from}) {
    final text = '${stack ?? ''}';
    final type = '${error.runtimeType}';
    final top = text
        .split('\n')
        .firstWhere((line) => line.startsWith('#0'), orElse: () => text);
    if (!_seen.add('$type $top')) return Future.value();
    final entry = {
      'at': clock.now().toUtc().toIso8601String(),
      'from': from,
      'type': type,
      'stack': text.substring(0, min(text.length, maxStack)),
    };
    return _last = _last.then((_) => _append(entry));
  }

  Future<void> _append(ErrorEntry entry) async {
    final all = [...await _stored(), entry];
    await _prefs.write(key, {'items': all.sublist(max(0, all.length - keep))});
  }

  /// 오래된 것부터. 남기는 중인 것까지 기다려 읽고, 읽지 못하면 비어 있다.
  Future<List<ErrorEntry>> read() => _last.then((_) => _stored());

  Future<List<ErrorEntry>> _stored() async => switch (await _prefs.read(key)) {
    Ok(value: {'items': final List<dynamic> items}) =>
      items.whereType<ErrorEntry>().toList(),
    _ => const [],
  };
}
