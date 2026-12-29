import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:return_assistant/features/return/application/state/return_state.dart';
import 'package:return_assistant/features/return/domain/value_object/verdict.dart';
import 'package:return_assistant/features/return/infrastructure/fake/fake_world.dart';
import 'package:return_assistant/features/return/ui/return_view.dart';

import 'screens.dart';

class _Camera extends StatefulWidget {
  const _Camera(this.onOpen);
  final VoidCallback onOpen;

  @override
  State<_Camera> createState() => _CameraState();
}

class _CameraState extends State<_Camera> {
  @override
  void initState() {
    super.initState();
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  testWidgets('안내를 닫거나 다시 찍을 때 카메라를 새로 켜지 않는다', (tester) async {
    var opened = 0;
    final still = StillReturn(const ReadingGuide());
    await tester.pumpWidget(
      app(
        withReturn(
          still,
          ReturnView(
            startedAt: DateTime.now(),
            fareRule: FakeServer.fareRule,
            camera: (_) => _Camera(() => opened++),
            onReportFault: () {},
          ),
        ),
      ),
    );
    for (final state in const [
      Shooting(20),
      NeedsMove(ParkingIssue.road, canSkip: true),
      Shooting(20),
    ]) {
      still.show(state);
      await tester.pump();
    }
    expect(opened, 1);
  });
}
