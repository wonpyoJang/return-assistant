import 'package:flutter/material.dart';
import 'package:return_assistant/design/tokens/colors.dart';
import 'package:return_assistant/design/tokens/shape.dart';

import '../../domain/entity/parking_log.dart';

/// 최근 주차의 점수를 오래된 것부터 늘어놓는다. 같은 내용이 아래 목록에 글로
/// 있어 화면 읽기는 건너뛴다.
class ScoreBars extends StatelessWidget {
  const ScoreBars(this.log, {super.key});
  final ParkingLog log;

  static const _height = 64.0;
  static const _lowest = 5.0;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :brightness) = Theme.of(context);
    final shown = log.records.take(ParkingLog.averaged).toList().reversed;
    return ExcludeSemantics(
      child: Container(
        height: _height,
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: Space.s8,
          children: [
            for (final record in shown)
              Flexible(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 24),
                  height: _lowest + (_height - _lowest) * _share(record.score),
                  decoration: BoxDecoration(
                    color: switch (record.score) {
                      null => colors.surfaceContainerHigh,
                      100 => colors.tertiary,
                      _ => DesignColors.infoSoft.on(brightness),
                    },
                    borderRadius: BorderRadius.circular(Space.s4),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  static double _share(int? score) => (score ?? 0) / 100;
}
