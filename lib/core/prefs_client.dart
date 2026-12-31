import 'dart:convert';
import 'dart:developer' as developer;

import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'result.dart';

enum PrefsFailure {
  /// 저장한 글이 약속한 모양이 아니다. 다시 읽어도 같다.
  unreadable,

  /// 휴대폰의 저장소가 읽거나 쓰지 못했다.
  unavailable,
}

final prefsClientProvider = Provider((_) => PrefsClient());

/// 휴대폰의 저장소에 JSON 객체를 두고 꺼낸다. 이름마다 무엇이 들었는지는
/// 호출하는 쪽이 안다. 저장소가 고장 나도 던지지 않고 실패를 돌려준다.
class PrefsClient {
  PrefsClient({SharedPreferencesAsync? prefs, this.log = _developerLog})
    : _prefs = prefs ?? SharedPreferencesAsync();

  /// 개발 도구에만 보이고 배포한 앱에서는 아무 일도 하지 않는다.
  static void _developerLog(String line) => developer.log(line, name: 'prefs');

  final SharedPreferencesAsync _prefs;

  /// 저장한 내용은 넘기지 않는다.
  final void Function(String line) log;

  /// 저장한 것이 없으면 [Ok]에 null이 들어 있다.
  Future<Result<Map<String, dynamic>?, PrefsFailure>> read(String key) async {
    final String? text;
    try {
      text = await _prefs.getString(key);
    } on Exception catch (cause) {
      return Failed(_unavailable('read $key', cause));
    }
    if (text == null) return const Ok(null);
    try {
      final json = jsonDecode(text);
      if (json is Map<String, dynamic>) return Ok(json);
      log('read $key: JSON 객체가 아니다');
    } on FormatException catch (cause) {
      log('read $key: ${cause.message}');
    }
    return const Failed(PrefsFailure.unreadable);
  }

  /// 문제가 없으면 null이다.
  Future<PrefsFailure?> write(String key, Map<String, Object?> value) =>
      _change('write $key', () => _prefs.setString(key, jsonEncode(value)));

  /// 문제가 없으면 null이다.
  Future<PrefsFailure?> remove(String key) =>
      _change('remove $key', () => _prefs.remove(key));

  Future<PrefsFailure?> _change(
    String name,
    Future<void> Function() change,
  ) async {
    try {
      await change();
      return null;
    } on Exception catch (cause) {
      return _unavailable(name, cause);
    }
  }

  PrefsFailure _unavailable(String name, Exception cause) {
    log('$name: ${cause.runtimeType}');
    return PrefsFailure.unavailable;
  }
}
