import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/return_draft.dart';
import '../dto/draft_json.dart';

class DeviceDraftStore implements DraftStore {
  static const _key = 'return_draft';
  final _prefs = SharedPreferencesAsync();

  @override
  Future<ReturnDraft?> load() async => draftFromText(
    await _prefs.getString(_key),
    log: (line) => developer.log(line, name: 'draft'),
  );

  @override
  Future<void> save(ReturnDraft draft) =>
      _prefs.setString(_key, draftToText(draft));

  @override
  Future<void> clear() => _prefs.remove(_key);
}
