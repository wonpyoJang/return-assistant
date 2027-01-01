import 'package:return_assistant/core/result.dart';
import 'package:return_assistant/l10n/generated/app_localizations.dart';

import '../domain/value_object/decision.dart';
import '../domain/value_object/ride_status.dart';
import '../domain/value_object/verdict.dart';

export 'package:return_assistant/l10n/generated/app_localizations.dart';

/// 도메인의 값을 이용자가 읽는 말로 바꾼다. 값이 늘면 컴파일이 막힌다.
extension Labels on AppLocalizations {
  /// 잠금 화면에 보일 말. 남도 보는 자리라 금액과 자전거 번호는 넣지 않는다.
  ({String title, String body, String? brief}) rideStatus(RideStatus status) =>
      switch (status) {
        OnRide(:final startedAt) => (
          title: rideStatusRiding,
          body: rideStatusStarted(startedAt.toLocal()),
          brief: null,
        ),
        ReturnPending(:final pressedAt, :final isOffline) => (
          title: rideStatusPending,
          body: isOffline
              ? rideStatusPendingOffline(pressedAt.toLocal())
              : rideStatusPendingOther(pressedAt.toLocal()),
          brief: rideStatusPendingBrief,
        ),
        RideEnded(:final minutes) => (
          title: rideStatusEnded,
          body: rideStatusEndedBody(minutes),
          brief: null,
        ),
      };

  String issueTitle(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileTitle,
    ParkingIssue.crosswalk => issueCrosswalkTitle,
    ParkingIssue.road => issueRoadTitle,
    ParkingIssue.otherPlace => issuePlaceTitle,
    ParkingIssue.fallen => issueFallenTitle,
    ParkingIssue.otherPosture => issuePostureTitle,
    ParkingIssue.noVehicle => issueNoVehicleTitle,
    ParkingIssue.otherPhoto => issuePhotoTitle,
  };

  String issueGuide(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileGuide,
    ParkingIssue.crosswalk => issueCrosswalkGuide,
    ParkingIssue.road => issueRoadGuide,
    ParkingIssue.otherPlace => issuePlaceGuide,
    ParkingIssue.fallen => issueFallenGuide,
    ParkingIssue.otherPosture => issueFallenGuide,
    ParkingIssue.noVehicle => issueNoVehicleGuide,
    ParkingIssue.otherPhoto => issueNoVehicleGuide,
  };

  String issuePaused(ParkingIssue issue) => switch (issue.family) {
    IssueFamily.place => moveFarePaused,
    IssueFamily.posture => standFarePaused,
    IssueFamily.photo => retakeFarePaused,
  };

  String issueRetake(ParkingIssue issue) => switch (issue.family) {
    IssueFamily.place => movedRetakeButton,
    IssueFamily.posture => stoodRetakeButton,
    IssueFamily.photo => retakeButton,
  };

  String issueOthers(Set<ParkingIssue> others) =>
      issueAlso(others.map(_issueName).join(', '));

  String _issueName(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => spotTactile,
    ParkingIssue.crosswalk => spotCrosswalk,
    ParkingIssue.road => spotRoad,
    ParkingIssue.otherPlace => spotPlace,
    ParkingIssue.fallen => spotFallen,
    ParkingIssue.otherPosture => spotPosture,
    ParkingIssue.noVehicle => issueNoVehicleTitle,
    ParkingIssue.otherPhoto => issuePhotoTitle,
  };

  /// 반납이 끝난 뒤에 보내는 말.
  String issueLate(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileLate,
    ParkingIssue.crosswalk => issueCrosswalkLate,
    ParkingIssue.road => issueRoadLate,
    ParkingIssue.otherPlace => issuePlaceLate,
    ParkingIssue.fallen => issueFallenLate,
    ParkingIssue.otherPosture => issueFallenLate,
    ParkingIssue.noVehicle => issueNoVehicleLate,
    ParkingIssue.otherPhoto => issueNoVehicleLate,
  };

  /// 이용자에게 말할 까닭이 없으면 null이다.
  String? reviewReason(ReviewReason reason) => switch (reason) {
    ReviewReason.noPhoto => reviewNoPhoto,
    ReviewReason.noAnswer => reviewNoAnswer,
    ReviewReason.unsure => reviewUnsure,
    ReviewReason.shadow || ReviewReason.watched => null,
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
    Failure.inProgress => problemInProgress,
    Failure.conflict => problemConflict,
    Failure.failing => problemFailing,
  };
}
