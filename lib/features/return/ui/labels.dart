import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../domain/value_object/decision.dart';
import '../domain/value_object/verdict.dart';

export 'package:return_assistant/l10n/generated/app_localizations.dart';

/// 도메인의 값을 이용자가 읽는 말로 바꾼다. 값이 늘면 컴파일이 막힌다.
extension Labels on AppLocalizations {
  String issueTitle(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileTitle,
    ParkingIssue.crosswalk => issueCrosswalkTitle,
    ParkingIssue.road => issueRoadTitle,
    ParkingIssue.fallen => issueFallenTitle,
    ParkingIssue.noVehicle => issueNoVehicleTitle,
  };

  String issueGuide(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileGuide,
    ParkingIssue.crosswalk => issueCrosswalkGuide,
    ParkingIssue.road => issueRoadGuide,
    ParkingIssue.fallen => issueFallenGuide,
    ParkingIssue.noVehicle => issueNoVehicleGuide,
  };

  String issuePaused(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving ||
    ParkingIssue.crosswalk ||
    ParkingIssue.road => moveFarePaused,
    ParkingIssue.fallen => standFarePaused,
    ParkingIssue.noVehicle => retakeFarePaused,
  };

  String issueRetake(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving ||
    ParkingIssue.crosswalk ||
    ParkingIssue.road => movedRetakeButton,
    ParkingIssue.fallen => stoodRetakeButton,
    ParkingIssue.noVehicle => retakeButton,
  };

  String issueOthers(Set<ParkingIssue> others) =>
      issueAlso(others.map(_issueName).join(', '));

  String _issueName(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => spotTactile,
    ParkingIssue.crosswalk => spotCrosswalk,
    ParkingIssue.road => spotRoad,
    ParkingIssue.fallen => spotFallen,
    ParkingIssue.noVehicle => issueNoVehicleTitle,
  };

  /// 반납이 끝난 뒤에 보내는 말.
  String issueLate(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileLate,
    ParkingIssue.crosswalk => issueCrosswalkLate,
    ParkingIssue.road => issueRoadLate,
    ParkingIssue.fallen => issueFallenLate,
    ParkingIssue.noVehicle => issueNoVehicleLate,
  };

  String reviewReason(ReviewReason reason) => switch (reason) {
    ReviewReason.noAnswer => reviewNoAnswer,
    ReviewReason.unsure => reviewUnsure,
    ReviewReason.shadow => reviewShadow,
    ReviewReason.skipped => reviewSkipped,
    ReviewReason.stillBlocked => reviewStillBlocked,
  };

  String failure(Failure failure) => switch (failure) {
    Failure.noPhoto => problemNoPhoto,
    Failure.unreachable => problemUnreachable,
    Failure.disconnected => problemDisconnected,
    Failure.insecure => problemInsecure,
    Failure.unreadable => problemUnreadable,
    Failure.timedOut => problemTimedOut,
    Failure.closed => problemClosed,
    Failure.denied => problemDenied,
    Failure.failing => problemFailing,
  };
}
