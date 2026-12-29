import 'package:flutter/material.dart';

import '../../domain/entity/parking_photo.dart';

/// `secondsLeft`가 없으면 촬영 안내를 읽는 중이거나 팝업에 가려져 있다.
typedef CameraStep = ({
  int? secondsLeft,
  bool covered,
  ValueChanged<ParkingPhoto> onPhoto,
  VoidCallback onCloseGuide,
  VoidCallback onCancel,
});
