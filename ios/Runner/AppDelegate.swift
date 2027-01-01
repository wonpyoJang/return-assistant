import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var lateNotice: LateNotice?
  private var connection: Connection?
  private var sound: Sound?
  private var shutterKeys: ShutterKeys?
  private var rideActivity: RideActivity?
  private let noticeTap = NoticeTap()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // 켜지기가 끝나기 전에 맡겨야 앱을 켠 알림도 받는다.
    UNUserNotificationCenter.current().delegate = noticeTap
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(
      application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    lateNotice?.received(pushToken: deviceToken)
  }

  /// 이 앱의 설정을 연다. 부르는 쪽은 lib/core/camera/device_camera.dart 하나다.
  private func listenForSettings(_ messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "return_assistant/settings", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        guard call.method == "open", let url = URL(string: UIApplication.openSettingsURLString)
        else { return result(FlutterMethodNotImplemented) }
        UIApplication.shared.open(url) { _ in result(nil) }
      }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()
    lateNotice = LateNotice(messenger: messenger)
    connection = Connection(messenger: messenger)
    sound = Sound(messenger: messenger)
    shutterKeys = ShutterKeys(messenger: messenger)
    rideActivity = RideActivity(messenger: messenger)
    listenForSettings(messenger)
  }
}

/// 누른 알림의 `link`를 QR 링크와 같은 길로 라우터에 넘긴다.
/// 어느 화면을 열지는 lib/app/landing.dart가 거른다.
/// 앱을 보고 있을 때 온 알림은 다루지 않아 iOS가 띄우지 않는다.
final class NoticeTap: NSObject, UNUserNotificationCenterDelegate {
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler done: @escaping () -> Void
  ) {
    if response.actionIdentifier == UNNotificationDefaultActionIdentifier,
      let link = response.notification.request.content.userInfo["link"] as? String
    {
      open(link)
    }
    done()
  }

  private func open(_ link: String) {
    let screens = UIApplication.shared.connectedScenes.compactMap {
      ($0 as? UIWindowScene)?.windows.first?.rootViewController
        as? FlutterViewController
    }
    guard let screen = screens.first else { return }
    if screen.isDisplayingFlutterUI {
      screen.pushRoute(link)
    } else {
      // 첫 장면이 그려져야 라우터가 듣는다.
      screen.setFlutterViewDidRenderCallback { [weak screen] in
        screen?.pushRoute(link)
      }
    }
  }
}
