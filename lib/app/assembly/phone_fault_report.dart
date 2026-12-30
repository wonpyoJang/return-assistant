import 'package:flutter_riverpod/misc.dart';

import '../../features/fault_report/application/fault_report_parts.dart';
import '../../features/fault_report/infrastructure/fake/fake_fault_server.dart';
import '../fake_ride.dart';

/// 아이폰 앱의 고장 신고. 카메라는 진짜, 신고를 받는 서버는 가짜다.
final phoneFaultReport = <Override>[
  faultServerProvider.overrideWith(
    (ref) => FakeFaultServer(isOffline: ref.watch(isOfflineProvider)),
  ),
];
