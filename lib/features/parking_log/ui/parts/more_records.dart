import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:return_assistant/design/components/buttons.dart';
import 'package:return_assistant/design/components/word_text.dart';
import 'package:return_assistant/design/tokens/shape.dart';
import 'package:return_assistant/design/tokens/type.dart';

import '../../application/state/parking_log_notifier.dart';
import '../labels.dart';

/// 목록의 끝. 화면에 가까워져 만들어지면 다음 기록을 읽는다. 읽을 때마다 새로
/// 만들어지도록 부르는 쪽이 key를 바꾼다.
class MoreRecords extends ConsumerStatefulWidget {
  const MoreRecords({super.key});

  @override
  ConsumerState<MoreRecords> createState() => _MoreRecordsState();
}

class _MoreRecordsState extends ConsumerState<MoreRecords> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // 화면을 만드는 중에는 상태를 바꿀 수 없다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_read());
    });
  }

  Future<void> _read() async {
    final read = await ref.read(parkingLogProvider.notifier).more();
    if (mounted) setState(() => _failed = !read);
  }

  @override
  Widget build(BuildContext context) {
    // 기기에서 바로 읽으므로 기다리라는 표시가 깜빡이지 않게 비워 둔다.
    if (!_failed) return const SizedBox(height: Extent.touch);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(Space.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: WordText(
              l10n.parkingMoreFailed,
              textAlign: TextAlign.center,
              style: DesignText.bodySm,
            ),
          ),
          QuietButton(l10n.parkingRetry, onPressed: () => unawaited(_read())),
        ],
      ),
    );
  }
}
