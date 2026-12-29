import 'package:flutter/material.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../domain/value_object/fault_part.dart';

export 'package:return_assistant/l10n/generated/app_localizations.dart';

extension FaultLabels on AppLocalizations {
  String faultPart(FaultPart part) => switch (part) {
    FaultPart.brake => faultBrake,
    FaultPart.wheel => faultWheel,
    FaultPart.handlebarOrSeat => faultHandlebarOrSeat,
    FaultPart.pedalOrChain => faultPedalOrChain,
    FaultPart.batteryOrMotor => faultBatteryOrMotor,
    FaultPart.other => faultOther,
  };
}

extension FaultIcon on FaultPart {
  IconData get icon => switch (this) {
    FaultPart.brake => Icons.front_hand_outlined,
    FaultPart.wheel => Icons.tire_repair,
    FaultPart.handlebarOrSeat => Icons.pedal_bike,
    FaultPart.pedalOrChain => Icons.link,
    FaultPart.batteryOrMotor => Icons.battery_alert,
    FaultPart.other => Icons.more_horiz,
  };
}
