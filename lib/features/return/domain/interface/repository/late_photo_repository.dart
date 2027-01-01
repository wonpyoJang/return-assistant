import '../../entity/parking_photo.dart';

/// 서버에 닿지 못해 나중에 올릴 사진의 번호를 보관한다.
abstract interface class LatePhotoRepository {
  /// 읽지 못하면 비어 있다.
  Future<List<ParkingPhoto>> load();

  Future<void> save(List<ParkingPhoto> photos);
}
