import '../domain/parking_judge.dart';
import '../domain/return_policy.dart';
import '../domain/server_answer.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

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

  /// 반납이 끝난 뒤에 보내는 말. 다시 찍을 일만 남은 문제는 보내지 않는다.
  String issueLate(ParkingIssue issue) => switch (issue) {
    ParkingIssue.tactilePaving => issueTactileLate,
    ParkingIssue.crosswalk => issueCrosswalkLate,
    ParkingIssue.road => issueRoadLate,
    ParkingIssue.fallen => issueFallenLate,
    ParkingIssue.noVehicle => issueNoVehicleGuide,
  };

  String reviewReason(ReviewReason reason) => switch (reason) {
    ReviewReason.noAnswer => reviewNoAnswer,
    ReviewReason.unsure => reviewUnsure,
    ReviewReason.shadow => reviewShadow,
    ReviewReason.skipped => reviewSkipped,
    ReviewReason.stillBlocked => reviewStillBlocked,
  };

  String serverProblem(ServerProblem problem) => switch (problem) {
    ServerProblem.unreachable => problemUnreachable,
    ServerProblem.disconnected => problemDisconnected,
    ServerProblem.insecure => problemInsecure,
    ServerProblem.unreadable => problemUnreadable,
    ServerProblem.timedOut => problemTimedOut,
    ServerProblem.closed => problemClosed,
    ServerProblem.denied => problemDenied,
    ServerProblem.failing => problemFailing,
  };
}
