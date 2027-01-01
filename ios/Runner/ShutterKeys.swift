import AVKit
import Flutter
import UIKit

/// 앱이 듣는 동안 볼륨 버튼과 카메라 컨트롤을 누르면 알린다.
/// 듣지 않는 동안에는 버튼이 원래 하던 일을 한다.
/// iOS 17.2부터 된다. 그 아래에서는 화면의 셔터로만 찍는다.
/// 듣는 쪽은 lib/core/camera/shutter_keys.dart 하나다.
final class ShutterKeys: NSObject, FlutterStreamHandler {
  private var interaction: UIInteraction?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    FlutterEventChannel(name: "return_assistant/shutter_keys", binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    stop()
    guard #available(iOS 17.2, *), let screen = Self.screen else { return nil }
    let interaction = AVCaptureEventInteraction { event in
      if event.phase == .ended { events(nil) }
    }
    screen.addInteraction(interaction)
    self.interaction = interaction
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    stop()
    return nil
  }

  private func stop() {
    if let interaction { interaction.view?.removeInteraction(interaction) }
    interaction = nil
  }

  private static var screen: UIView? {
    UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.windows.first?.rootViewController?.view }
      .first
  }
}
