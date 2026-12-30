import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/parking_log/ui/parking_history_view.dart';
import '../features/parking_log/ui/parking_record_view.dart';
import 'router.dart';

class ParkingHistoryPage extends StatelessWidget {
  const ParkingHistoryPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ParkingHistoryView(
      onOpen: (returnId) => openParking(context, returnId),
      onClose: () => context.pop(),
    ),
  );
}

class ParkingRecordPage extends StatelessWidget {
  const ParkingRecordPage(this.returnId, {super.key});
  final String returnId;

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: ParkingRecordView(returnId, onClose: () => context.pop()));
}
