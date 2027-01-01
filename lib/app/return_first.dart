import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:return_assistant/design/design.dart';
import '../features/return/application/state/return_notifier.dart';
import '../features/return/application/state/return_state.dart';
import '../l10n/generated/app_localizations.dart';

const _name = 'returnFirst';

/// 하던 주행이나 반납을 두고 다른 자전거로 넘어가도 되는지. 앱을 켜는 중이면
/// 주행 화면이 떠 있어도 아직 타지 않았다. 이어 가는 반납은 그때도 먼저다.
bool mayLeaveRide(BuildContext screen, {required bool opening}) =>
    switch (_state(screen)) {
      Returned() => true,
      Riding() => opening,
      _ => false,
    };

/// 반납하는 중에는 제한 시간이 흐르므로 화면을 가리지 않는다.
void tellToReturnFirst(BuildContext screen) {
  if (_state(screen) is! Riding || _isTelling(screen)) return;
  unawaited(
    showDialog<void>(
      context: screen,
      useRootNavigator: false,
      useSafeArea: false,
      // 반 접은 화면에서 창은 한 칸에만 놓이지만 바탕은 모두 어두워야 한다.
      barrierColor: DesignColors.scrim,
      anchorPoint: const Offset(double.maxFinite, double.maxFinite),
      routeSettings: const RouteSettings(name: _name),
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return Material(
          type: MaterialType.transparency,
          child: Popup(
            picture: const Icon(Icons.pedal_bike),
            title: l10n.returnFirstTitle,
            body: [l10n.returnFirstBody],
            button: l10n.keepRidingButton,
            onPressed: () => Navigator.pop(context),
            dims: false,
          ),
        );
      },
    ),
  );
}

/// 맨 위의 화면을 묻는 방법이 따로 없어, 아무것도 닫지 않는 `popUntil`로 본다.
bool _isTelling(BuildContext screen) {
  late final Route<dynamic> top;
  Navigator.of(screen).popUntil((route) {
    top = route;
    return true;
  });
  return top.settings.name == _name;
}

ReturnState _state(BuildContext screen) =>
    ProviderScope.containerOf(screen, listen: false).read(returnProvider);
