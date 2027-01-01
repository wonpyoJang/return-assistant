import '../../domain/entity/parking_photo.dart';

/// 서버에 올리지 못한 사진 하나. 사진은 주차 기록에 있어 번호만 적는다.
class LatePhotoDto {
  const LatePhotoDto({required this.photoId, required this.returnId});

  final String photoId;
  final String returnId;

  /// 모양이 다른 것은 올릴 수 없으므로 버린다.
  static List<LatePhotoDto> listOf(Map<String, dynamic>? json) => [
    if (json?['photos'] case final List<Object?> photos)
      for (final photo in photos)
        if (photo case {
          'photo_id': final String photoId,
          'return_id': final String returnId,
        })
          LatePhotoDto(photoId: photoId, returnId: returnId),
  ];

  static Map<String, Object?> jsonOf(List<LatePhotoDto> photos) => {
    'photos': [
      for (final photo in photos)
        {'photo_id': photo.photoId, 'return_id': photo.returnId},
    ],
  };

  ParkingPhoto toPhoto() => ParkingPhoto(photoId, returnId: returnId);
}
