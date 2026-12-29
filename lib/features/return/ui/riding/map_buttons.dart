import 'package:flutter/material.dart';

import '../labels.dart';
import 'pin_dot.dart';
import '../../../../design/tokens/colors.dart';

/// 「고장 신고」만 눌린다. 나머지는 원본의 모양만 있어 스크린 리더가 읽지 않는다.
class MapButtons extends StatelessWidget {
  const MapButtons({required this.onReportFault, super.key});
  final VoidCallback onReportFault;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 120),
      child: Stack(
        children: [
          const Align(
            alignment: Alignment(0, 0.42),
            child: PinDot(size: 21, halo: 11),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 8,
                children: [
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ExcludeSemantics(
                          child: _Pill(
                            icon: Icons.person_add_alt_1,
                            label: l10n.ridingAddRider,
                          ),
                        ),
                        _Pill(
                          icon: Icons.build_outlined,
                          label: l10n.ridingReportFault,
                          onTap: onReportFault,
                        ),
                      ],
                    ),
                  ),
                  const CircleAvatar(
                    radius: 24,
                    backgroundColor: DesignColors.control,
                    child: Icon(Icons.replay, size: 20, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, textTheme: texts) = Theme.of(context);
    return Semantics(
      button: onTap != null,
      child: Material(
        color: colors.surface,
        shape: const StadiumBorder(),
        elevation: 3,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                Icon(icon, size: 18),
                Flexible(
                  child: Text(
                    label,
                    // 지도 위의 자리가 좁아 덜 키운다.
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: onTap == null ? 1 : 1.5),
                    style: texts.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
