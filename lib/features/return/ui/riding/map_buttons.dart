import 'package:flutter/material.dart';

import '../labels.dart';
import 'pin_dot.dart';

/// 모양만 있다. 누를 수 없으므로 스크린 리더도 읽지 않는다.
class MapButtons extends StatelessWidget {
  const MapButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 120),
        child: Stack(
          children: [
            const Align(
              alignment: Alignment(0, 0.42),
              child: PinDot(size: 21, halo: 11),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 9,
                ),
                decoration: ShapeDecoration(
                  color: colors.surface,
                  shape: const StadiumBorder(),
                  shadows: const [
                    BoxShadow(color: Color(0x26000000), blurRadius: 8),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Icon(Icons.person_add_alt_1, size: 18),
                    Text(
                      AppLocalizations.of(context).ridingAddRider,
                      textScaler: TextScaler.noScaling,
                      style: texts.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Align(
              alignment: Alignment.bottomRight,
              child: Padding(
                padding: EdgeInsets.fromLTRB(0, 0, 12, 10),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: Color(0xFF3B3C40),
                  child: Icon(Icons.replay, size: 20, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
