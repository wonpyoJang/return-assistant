import 'dart:convert';
import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entity/return_draft.dart';
import '../../domain/repository/draft_repository.dart';
import '../dto/draft_dto.dart';

class DeviceDraftRepository implements DraftRepository {
  DeviceDraftRepository({
    SharedPreferencesAsync? prefs,
    this.log = _developerLog,
  }) : _prefs = prefs ?? SharedPreferencesAsync();

  static const _key = 'return_draft';
  final SharedPreferencesAsync _prefs;

  /// 기록의 내용은 넘기지 않는다.
  final void Function(String line) log;

  static void _developerLog(String line) => developer.log(line, name: 'draft');

  /// 깨진 기록은 이어 갈 수 없으므로 없는 것으로 본다.
  @override
  Future<ReturnDraft?> load() async {
    final text = await _prefs.getString(_key);
    if (text == null) return null;
    try {
      return switch (jsonDecode(text)) {
        final Map<String, dynamic> json => DraftDto.fromJson(json).toDraft(),
        _ => throw const FormatException('반납 기록이 JSON 객체가 아니다'),
      };
    } on FormatException catch (cause) {
      log('이어 갈 반납 기록을 읽지 못함: ${cause.message}');
      return null;
    }
  }

  @override
  Future<void> save(ReturnDraft draft) =>
      _prefs.setString(_key, jsonEncode(DraftDto.of(draft).toJson()));

  @override
  Future<void> clear() => _prefs.remove(_key);
}
