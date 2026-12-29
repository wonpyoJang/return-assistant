import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 기기 저장소 대신 쓰는 한 칸짜리 저장소.
class MemoryPrefs extends Fake implements SharedPreferencesAsync {
  final _values = <String, String>{};

  String? get text => _values.values.firstOrNull;
  set text(String? value) {
    _values.clear();
    if (value != null) _values['text'] = value;
  }

  @override
  Future<String?> getString(String key) async => text;

  @override
  Future<void> setString(String key, String value) async => text = value;

  @override
  Future<void> remove(String key) async => text = null;
}
