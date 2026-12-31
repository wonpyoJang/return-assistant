import AudioToolbox
import Flutter

/// 짧은 효과음을 낸다. 시스템 효과음이라 무음 스위치를 따르고 음악을 끊지 않는다.
/// 호출하는 쪽은 lib/core/sound/phone_sound.dart 하나다.
final class Sound: NSObject {
  private var praise: SystemSoundID = 0

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    let key = FlutterDartProject.lookupKey(forAsset: "assets/return/sounds/praise.wav")
    if let url = Bundle.main.url(forResource: key, withExtension: nil) {
      AudioServicesCreateSystemSoundID(url as CFURL, &praise)
    }
    FlutterMethodChannel(name: "return_assistant/sound", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard call.method == "praise", let self else {
          return result(FlutterMethodNotImplemented)
        }
        // 파일을 읽지 못했으면 0이고, 이때는 아무 소리도 나지 않는다.
        if self.praise != 0 { AudioServicesPlaySystemSound(self.praise) }
        result(nil)
      }
  }
}
