import ActivityKit
import Flutter
import UIKit

/// 잠금 화면과 다이내믹 아일랜드에 지금 주행을 띄우고 바꾼다. 그리는 일은
/// ios/RideWidget/이 한다. iOS 16.2부터 되고, 그 아래에서는 아무 일도 하지 않는다.
/// 호출하는 쪽은 lib/features/return/infrastructure/device/phone_ride_display.dart
/// 하나다.
final class RideActivity: NSObject {
  /// 끝난 주행을 잠금 화면에 남겨 두는 시간.
  private static let endedShown: TimeInterval = 15 * 60

  /// 빠르게 이어 온 상태가 뒤바뀌지 않게 하나씩 처리한다.
  private var last: Task<Void, Never>?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    FlutterMethodChannel(name: "return_assistant/ride_display", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard call.method == "show", let values = call.arguments as? [String: Any] else {
          return result(FlutterMethodNotImplemented)
        }
        if #available(iOS 16.2, *) { self?.show(values) }
        result(nil)
      }
  }

  @available(iOS 16.2, *)
  private func show(_ values: [String: Any]) {
    guard let stage = (values["state"] as? String).flatMap(RideAttributes.Stage.init),
      let title = values["title"] as? String, let body = values["body"] as? String
    else { return }
    let content = ActivityContent(
      state: RideAttributes.ContentState(
        stage: stage, title: title, body: body, brief: values["brief"] as? String),
      staleDate: nil)
    let startedAtMs = (values["startedAtMs"] as? NSNumber)?.doubleValue
    last = Task { @MainActor [last] in
      await last?.value
      switch stage {
      case .riding:
        guard let startedAtMs else { return }
        await Self.start(Date(timeIntervalSince1970: startedAtMs / 1000), content)
      case .pending:
        for ride in Activity<RideAttributes>.activities { await ride.update(content) }
      case .ended:
        for ride in Activity<RideAttributes>.activities {
          await ride.end(
            content, dismissalPolicy: .after(.now.addingTimeInterval(Self.endedShown)))
        }
      }
    }
  }

  /// 앱을 켜는 중에는 아직 띄울 수 없어, 화면이 앞에 온 뒤에 띄운다.
  @available(iOS 16.2, *)
  @MainActor
  private static func start(_ startedAt: Date, _ content: ActivityContent<RideAttributes.ContentState>)
    async
  {
    for old in Activity<RideAttributes>.activities {
      await old.end(nil, dismissalPolicy: .immediate)
    }
    if UIApplication.shared.applicationState != .active {
      let center = NotificationCenter.default
      for await _ in center.notifications(named: UIApplication.didBecomeActiveNotification) {
        break
      }
    }
    // 이용자가 설정에서 껐거나 자리가 없으면 띄우지 않고 주행을 이어 간다.
    _ = try? Activity.request(
      attributes: RideAttributes(startedAt: startedAt), content: content)
  }
}
