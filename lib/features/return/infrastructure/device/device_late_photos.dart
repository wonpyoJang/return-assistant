import 'package:return_assistant/core/result.dart';

import '../../domain/entity/parking_photo.dart';
import '../../domain/interface/repository/late_photo_repository.dart';
import '../dto/late_photo_dto.dart';
import 'late_photo_client.dart';

/// 휴대폰에 보관한다. 실패하면 사진을 올리지 못할 뿐 반납은 그대로다.
class DeviceLatePhotos implements LatePhotoRepository {
  DeviceLatePhotos(this._client);

  final LatePhotoClient _client;

  @override
  Future<List<ParkingPhoto>> load() async => switch (await _client.read()) {
    Ok(:final value) => [for (final dto in value) dto.toPhoto()],
    Failed() => const [],
  };

  @override
  Future<void> save(List<ParkingPhoto> photos) => _client.write([
    for (final photo in photos)
      if (photo.returnId case final returnId?)
        LatePhotoDto(photoId: photo.id, returnId: returnId),
  ]);
}
