import Flutter
import UIKit
import UserNotifications

/// 늦은 답을 기다리는 동안 앱을 깨워 두고, 문제가 있으면 알림을 띄운다.
/// 앱이 꺼졌을 때 서버가 대신 알리도록 푸시 주소도 받아 둔다.
/// 앱을 보고 있을 때는 iOS가 알림을 숨기고, 앱 안의 알림이 대신 말한다.
/// 호출하는 쪽은 lib/features/return/infrastructure/device/phone_notice.dart 하나다.
final class LateNotice: NSObject {
  private var waits: [String: UIBackgroundTaskIdentifier] = [:]
  private let center = UNUserNotificationCenter.current()

  /// 서버가 푸시를 보낼 주소. 애플이 저장하지 말라고 해서 켤 때마다 새로 받는다.
  private var pushAddress: String?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    let channel = FlutterMethodChannel(
      name: "return_assistant/late_notice", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
    // 알림을 허용하기 전에도 주소는 받을 수 있다. 푸시 권한 없이 만든 앱이면
    // 실패하고, 앱이 스스로 띄우는 알림만 남는다.
    UIApplication.shared.registerForRemoteNotifications()
  }

  func received(pushToken: Data) {
    pushAddress = pushToken.map { String(format: "%02x", $0) }.joined()
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let values = call.arguments as? [String: String] ?? [:]
    switch (call.method, values["id"]) {
    case ("askPermission", _):
      center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
        DispatchQueue.main.async { result(allowed) }
      }
    case ("pushAddress", _):
      result(pushAddress)
    case ("waitFor", let id?):
      wait(for: id)
      result(nil)
    case ("finish", let id?):
      guard let title = values["title"], let body = values["body"] else {
        stopWaiting(for: id)
        return result(nil)
      }
      show(id: id, title: title, body: body) { [weak self] in
        self?.stopWaiting(for: id)
        result(nil)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func wait(for id: String) {
    stopWaiting(for: id)
    // 시간이 다 됐는데 끝내지 않으면 iOS가 앱을 강제로 끈다.
    waits[id] = UIApplication.shared.beginBackgroundTask(withName: id) { [weak self] in
      self?.stopWaiting(for: id)
    }
  }

  private func stopWaiting(for id: String) {
    guard let task = waits.removeValue(forKey: id) else { return }
    UIApplication.shared.endBackgroundTask(task)
  }

  private func show(
    id: String, title: String, body: String, done: @escaping () -> Void
  ) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
    center.add(request) { _ in DispatchQueue.main.async(execute: done) }
  }
}
