import 'package:flutter/foundation.dart';

/// `onPhoto`에는 찍은 사진의 경로를 넘긴다.
typedef ShootingStep = ({ValueChanged<String> onPhoto, VoidCallback onClose});
