package dev.sample.return_assistant

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

// 짧은 효과음을 낸다. 시스템 효과음으로 내어 무음과 진동 모드를 따른다.
// 호출하는 쪽은 lib/core/sound/phone_sound.dart 하나다.
class Sound(context: Context, messenger: BinaryMessenger) {
    private val pool = SoundPool.Builder()
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        )
        .build()
    private val praise = load(context)

    init {
        MethodChannel(messenger, "return_assistant/sound").setMethodCallHandler { call, result ->
            if (call.method != "praise") {
                result.notImplemented()
            } else {
                // 파일을 읽지 못했으면 0이고, 이때는 아무 소리도 나지 않는다.
                if (praise != 0) pool.play(praise, 1f, 1f, 1, 0, 1f)
                result.success(null)
            }
        }
    }

    private fun load(context: Context): Int = try {
        val key = FlutterInjector.instance().flutterLoader()
            .getLookupKeyForAsset("assets/return/sounds/praise.wav")
        context.assets.openFd(key).use { pool.load(it, 1) }
    } catch (_: IOException) {
        0
    }

    fun release() = pool.release()
}
