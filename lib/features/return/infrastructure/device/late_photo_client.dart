import 'package:return_assistant/core/prefs_client.dart';
import 'package:return_assistant/core/result.dart';

import '../dto/late_photo_dto.dart';

/// 나중에 올릴 사진의 번호를 저장하는 이름과 모양을 아는 단 한 곳.
class LatePhotoClient {
  LatePhotoClient(this._prefs);

  static const _key = 'late_photos';

  final PrefsClient _prefs;

  Future<Result<List<LatePhotoDto>, PrefsFailure>> read() async =>
      switch (await _prefs.read(_key)) {
        Ok(:final value) => Ok(LatePhotoDto.listOf(value)),
        Failed(:final failure) => Failed(failure),
      };

  Future<PrefsFailure?> write(List<LatePhotoDto> photos) => photos.isEmpty
      ? _prefs.remove(_key)
      : _prefs.write(_key, LatePhotoDto.jsonOf(photos));
}
