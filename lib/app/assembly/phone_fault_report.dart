import 'package:flutter_riverpod/misc.dart';

import '../../features/fault_report/application/fault_report_parts.dart';
import '../../features/fault_report/infrastructure/fake/fake_fault_server.dart';
import '../fake_ride.dart';

/// 고장 신고. 신고를 받는 서버가 없어 휴대폰 앱과 웹 데모 모두 가짜가 받는다.
final phoneFaultReport = <Override>[
  faultServerProvider.overrideWith(
    (ref) => FakeFaultServer(isOffline: ref.watch(isOfflineProvider)),
  ),
];
