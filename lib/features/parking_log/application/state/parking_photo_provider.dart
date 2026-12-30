import 'package:riverpod/riverpod.dart';

import '../parking_log_parts.dart';

/// 반납 번호로 찾은 사진. 화면을 닫으면 메모리에서 버린다.
final parkingPhotoProvider = FutureProvider.autoDispose
    .family<List<int>?, String>(
      (ref, returnId) =>
          ref.watch(parkingLogRepositoryProvider).photo(returnId),
    );
