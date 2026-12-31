import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 휴대폰 저장소 대신 쓰는 한 칸짜리 저장소.
// 라이브러리의 클래스가 @immutable이지만 테스트에서는 내용을 바꿔야 한다.
// ignore: must_be_immutable
class MemoryPrefs extends Fake implements SharedPreferencesAsync {
  String? text;

  /// 저장 공간이 없거나 저장소가 고장 난 휴대폰.
  bool broken = false;

  void _check() {
    if (broken) throw PlatformException(code: 'broken');
  }

  @override
  Future<String?> getString(String key) async {
    _check();
    return text;
  }

  @override
  Future<void> setString(String key, String value) async {
    _check();
    text = value;
  }

  @override
  Future<void> remove(String key) async {
    _check();
    text = null;
  }
}
