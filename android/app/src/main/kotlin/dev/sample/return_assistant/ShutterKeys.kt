package dev.sample.return_assistant

import android.view.KeyEvent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel

// 앱이 듣는 동안 볼륨 버튼을 누르면 알린다.
// 듣지 않는 동안에는 버튼이 원래대로 소리를 조절한다.
// 듣는 쪽은 lib/core/camera/shutter_keys.dart 하나다.
class ShutterKeys(messenger: BinaryMessenger) : EventChannel.StreamHandler {
    private var events: EventChannel.EventSink? = null
    private var held: Int? = null

    init {
        EventChannel(messenger, "return_assistant/shutter_keys").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        events = sink
    }

    override fun onCancel(arguments: Any?) {
        events = null
    }

    // 누른 것을 가져갔으면 뗄 때까지 가져간다. 그사이 찍혀서 듣기를 멈춰도
    // 소리가 바뀌지 않는다.
    fun take(event: KeyEvent): Boolean {
        if (event.keyCode !in KEYS) return false
        if (event.keyCode == held) {
            if (event.action == KeyEvent.ACTION_UP) held = null
            return true
        }
        val sink = events ?: return false
        if (event.action != KeyEvent.ACTION_DOWN || event.repeatCount > 0) return false
        held = event.keyCode
        sink.success(null)
        return true
    }

    private companion object {
        val KEYS = setOf(
            KeyEvent.KEYCODE_VOLUME_DOWN,
            KeyEvent.KEYCODE_VOLUME_UP,
            KeyEvent.KEYCODE_CAMERA,
        )
    }
}
