import 'package:flutter/material.dart';

/// 카메라 화면을 글자가 다 덮지 않게 한다.
TextScaler cameraScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2);
