import 'package:riverpod/riverpod.dart';

import '../domain/interface/port/fault_server.dart';

/// 고장 신고가 쓰는 의존성. 진짜와 가짜 가운데 무엇을 쓸지는 `lib/app/`이 정한다.
final faultServerProvider = Provider<FaultServer>(
  (_) => throw StateError('faultServerProvider에 부품을 넣어야 한다'),
);
