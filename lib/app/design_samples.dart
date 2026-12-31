import 'package:flutter/material.dart';

import '../design/components/amount_row.dart';
import '../design/components/buttons.dart';
import '../design/components/ends_row.dart';
import '../design/components/large_text.dart';
import '../design/components/map_pill.dart';
import '../design/components/notice.dart';
import '../design/components/pick_tile.dart';
import '../design/components/popup.dart';
import '../design/components/shutter.dart';
import '../design/components/small_badge.dart';
import '../design/components/summary_card.dart';
import '../design/components/toast.dart';
import '../design/components/warning_sign.dart';
import '../design/components/word_text.dart';
import '../design/layouts/actions_layout.dart';
import '../design/layouts/outcome_layout.dart';
import '../design/layouts/shooting_layout.dart';
import '../design/layouts/waiting_layout.dart';
import '../design/tokens/colors.dart';
import '../design/tokens/type.dart';
import '../features/return/ui/parts/busy_pictures.dart';
import '../features/return/ui/riding/map_sketch.dart';
import '../l10n/generated/app_localizations.dart';

typedef DesignGroup = ({String title, List<DesignSample> samples});

/// 부품 하나를 한 가지 모양으로 세워 둔 것.
class DesignSample {
  const DesignSample(this.name, this.part, {this.ground, this.height});

  /// 부품의 클래스 이름. 모양이 여럿이면 ` · ` 뒤에 덧붙인다.
  final String name;
  final Widget part;

  /// 부품이 화면 바탕이 아닌 곳에 놓일 때의 바탕색.
  final Color? ground;

  /// 화면을 채우는 틀은 높이를 정해 준다.
  final double? height;
}

void _nothing() {}

/// 모아 보는 화면과 대비 테스트가 같은 견본을 쓴다.
List<DesignGroup> designGroups(AppLocalizations l10n) => [
  (
    title: l10n.designButtons,
    samples: [
      for (final (on, ground) in [
        (ButtonGround.surface, null),
        (ButtonGround.warning, DesignColors.warning),
        (ButtonGround.camera, DesignColors.camera),
      ]) ...[
        DesignSample(
          'MainButton · ${on.name}',
          MainButton(l10n.returnButton, on: on, onPressed: _nothing),
          ground: ground,
        ),
        DesignSample(
          'QuietButton · ${on.name}',
          QuietButton(l10n.keepRidingButton, on: on, onPressed: _nothing),
          ground: ground,
        ),
      ],
      DesignSample(
        'MainButton · disabled',
        MainButton(l10n.faultSend, onPressed: null),
      ),
      for (final (state, onPressed) in [('ready', _nothing), ('off', null)])
        DesignSample(
          'Shutter · $state',
          Shutter(label: l10n.cameraShoot, onPressed: onPressed),
          ground: DesignColors.camera,
        ),
      DesignSample(
        'MapPill',
        Stack(
          alignment: Alignment.center,
          children: [
            const Positioned.fill(child: MapSketch()),
            MapPill(
              icon: Icons.build_outlined,
              label: l10n.ridingReportFault,
              onTap: _nothing,
            ),
          ],
        ),
        height: 120,
      ),
      for (final picked in [false, true])
        DesignSample(
          'PickTile · ${picked ? 'picked' : 'plain'}',
          Builder(
            // 앱처럼 글자가 크면 한 줄에 한 칸만 둔다.
            builder: (context) => SizedBox(
              width: pinsActions(context) ? 104 : double.infinity,
              child: PickTile(
                icon: Icons.back_hand_outlined,
                label: l10n.faultBrake,
                picked: picked,
                onTap: _nothing,
              ),
            ),
          ),
        ),
    ],
  ),
  (
    title: l10n.designRows,
    samples: [
      for (final look in BadgeLook.values)
        DesignSample(
          'SmallBadge · ${look.name}',
          SmallBadge(switch (look) {
            BadgeLook.member => l10n.membershipName,
            BadgeLook.plain => l10n.ridingPerMinute(l10n.fare(250)),
            BadgeLook.tip || BadgeLook.brightTip => 'TIP!',
            BadgeLook.time => l10n.cameraSecondsLeft(20),
          }, look: look),
          ground: switch (look) {
            BadgeLook.member || BadgeLook.plain => null,
            _ => DesignColors.camera,
          },
        ),
      for (final (kind, name, amount) in [
        (AmountKind.plain, l10n.returnedFullFare, l10n.fare(4450)),
        (
          AmountKind.discount,
          l10n.returnedDiscount,
          l10n.discountAmount(l10n.fare(2700)),
        ),
        (AmountKind.total, l10n.returnedTotal, l10n.fare(1750)),
      ])
        DesignSample(
          'AmountRow · ${kind.name}',
          AmountRow(
            name,
            amount,
            kind: kind,
            membership: kind == AmountKind.discount
                ? l10n.membershipName
                : null,
          ),
        ),
      DesignSample(
        'EndsRow',
        EndsRow(
          start: Text(l10n.ridingPayment, style: DesignText.bodySm),
          end: Text(l10n.ridingPaymentCard, style: DesignText.body),
        ),
      ),
      DesignSample(
        'SummaryCard',
        SummaryCard(child: Text(l10n.faultBrake, style: DesignText.titleSm)),
      ),
    ],
  ),
  (
    title: l10n.designNotices,
    samples: [
      const DesignSample('WarningSign', WarningSign()),
      DesignSample('Toast', Toast(l10n.ridingCancelled)),
      DesignSample('WordText', WordText(l10n.issueRoadLate)),
      DesignSample(
        'LargeTextBar',
        LargeTextBar(
          builder: (controller) => ListView(
            controller: controller,
            children: [WordText(l10n.issueRoadLate)],
          ),
        ),
        height: 120,
      ),
      DesignSample(
        'LargeTextScroll',
        LargeTextScroll(child: WordText(l10n.issueRoadLate)),
        height: 120,
      ),
      DesignSample('Notice · line', Notice.line(l10n.faultUnsafe)),
      DesignSample(
        'Notice · card',
        Notice.card(title: l10n.issueRoadTitle, body: l10n.issueRoadLate),
      ),
      DesignSample(
        'TopNotice',
        TopNotice(
          title: l10n.issueTactileTitle,
          body: l10n.issueTactileLate,
          button: l10n.noticeSeen,
          onPressed: _nothing,
        ),
      ),
      DesignSample(
        'Popup · plain',
        Popup(
          picture: const Icon(Icons.cloud_off),
          title: l10n.sendFailedTitle,
          body: l10n.sendFailedBody.split('\n'),
          button: l10n.sendNowButton,
          onPressed: _nothing,
        ),
        height: 560,
      ),
      DesignSample(
        'Popup · warns',
        Popup(
          picture: const Icon(Icons.warning_amber_rounded),
          title: l10n.issueTactileTitle,
          body: [l10n.issueTactileGuide, l10n.moveFarePaused],
          button: l10n.movedRetakeButton,
          onPressed: _nothing,
          secondary: l10n.returnAnywayButton,
          onSecondary: _nothing,
          warns: true,
        ),
        height: 560,
      ),
    ],
  ),
  (
    title: l10n.designLayouts,
    samples: [
      DesignSample(
        'ShootingLayout',
        ShootingLayout(
          title: l10n.cameraTitle,
          backLabel: l10n.keepRidingButton,
          onBack: _nothing,
          viewfinder: const ColoredBox(color: DesignColors.control),
          timeLeft: l10n.cameraSecondsLeft(20),
          sides: (Icons.sync, Icons.flashlight_off_outlined),
          shootLabel: l10n.cameraShoot,
          onShoot: _nothing,
          tip: l10n.cameraTip,
          tipBadge: 'TIP!',
        ),
        ground: DesignColors.camera,
        height: 640,
      ),
      DesignSample(
        'NoCameraLayout',
        NoCameraLayout(
          title: l10n.cameraFailedTitle,
          body: l10n.cameraFailedBody,
          button: l10n.returnWithoutPhoto,
          onPressed: _nothing,
          secondary: l10n.keepRidingButton,
          onSecondary: _nothing,
        ),
        height: 640,
      ),
      DesignSample(
        'WaitingLayout',
        WaitingLayout(
          title: l10n.judgingTitle,
          body: l10n.judgingBody(4),
          picture: const LookingPicture(),
        ),
        height: 640,
      ),
      DesignSample(
        'ActionsLayout',
        ActionsLayout(
          centered: true,
          actions: [
            QuietButton(l10n.faultGiveUp, onPressed: _nothing),
            MainButton(l10n.faultSendAgain, onPressed: _nothing),
          ],
          child: Text(l10n.faultNotSentTitle, style: DesignText.titleXl),
        ),
        height: 640,
      ),
      DesignSample(
        'OutcomeLayout',
        OutcomeLayout(
          picture: const WarningSign(),
          urgent: true,
          title: l10n.faultStopTitle,
          body: l10n.faultStopBody,
          actions: [
            QuietButton(l10n.faultBackToRide, onPressed: _nothing),
            MainButton(l10n.returnButton, onPressed: _nothing),
          ],
        ),
        height: 640,
      ),
    ],
  ),
];
