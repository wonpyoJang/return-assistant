import 'package:flutter/material.dart';
import 'package:return_assistant/design/layouts/actions_layout.dart';

import '../labels.dart';
import 'pin_dot.dart';
import '../../../../design/tokens/colors.dart';
import '../../../../design/components/map_pill.dart';

/// 「고장 신고」만 눌린다. 나머지는 원본의 모양만 있어 스크린 리더가 읽지 않는다.
class MapButtons extends StatelessWidget {
  const MapButtons({required this.onReportFault, super.key});
  final VoidCallback onReportFault;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      // 안내 한 줄이 끼어도 예상 요금이 밀려나지 않을 만큼만 남긴다.
      constraints: const BoxConstraints(minHeight: 88),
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
                        // 모양만 있는 버튼이라, 큰 글자에서는 자리를 내준다.
                        if (pinsActions(context))
                          MapPill(
                            icon: Icons.person_add_alt_1,
                            label: l10n.ridingAddRider,
                          ),
                        MapPill(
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
