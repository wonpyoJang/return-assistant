import 'package:flutter/material.dart';
import 'package:return_assistant/design/tokens/colors.dart';

import '../features/fault_report/ui/shooting/shooting_frame.dart';
import '../features/fault_report/ui/shooting/shooting_step.dart';

/// 웹 데모의 가짜 카메라. 늘 같은 자전거 그림이 비친다.
class FakeFaultCamera extends StatelessWidget {
  const FakeFaultCamera(this.step, {super.key});
  final ShootingStep step;

  @override
  Widget build(BuildContext context) => ShootingFrame(
    viewfinder: const ColoredBox(
      color: Color(0xFF55585E),
      child: Icon(Icons.pedal_bike, size: 200, color: DesignColors.onCamera),
    ),
    onShoot: () => step.onPhoto('fake.jpg'),
    onClose: step.onClose,
  );
}
