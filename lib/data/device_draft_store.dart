import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/return_draft.dart';
import 'draft_json.dart';

class DeviceDraftStore implements DraftStore {
  static const _key = 'return_draft';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<ReturnDraft?> load() async {
    final text = await _prefs.getString(_key);
    if (text == null) return null;
    return draftFromJson(jsonDecode(text) as Map<String, dynamic>);
  }

  @override
  Future<void> save(ReturnDraft draft) =>
      _prefs.setString(_key, jsonEncode(draftToJson(draft)));

  @override
  Future<void> clear() => _prefs.remove(_key);
}
