import Flutter
import Network

/// 앱이 듣는 동안 「지금 통신이 되는지」를 바뀔 때마다 보낸다.
/// 언제 돌아왔는지는 Dart가 가린다.
/// 듣는 쪽은 lib/features/return/infrastructure/device/phone_connection.dart 하나다.
final class Connection: NSObject, FlutterStreamHandler {
  private var monitor: NWPathMonitor?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    FlutterEventChannel(name: "return_assistant/connection", binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    monitor?.cancel()
    // 한 번 멈춘 것은 다시 켤 수 없어 들을 때마다 새로 만든다.
    let monitor = NWPathMonitor()
    monitor.pathUpdateHandler = { path in events(path.status == .satisfied) }
    monitor.start(queue: .main)
    self.monitor = monitor
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    monitor?.cancel()
    monitor = nil
    return nil
  }
}
