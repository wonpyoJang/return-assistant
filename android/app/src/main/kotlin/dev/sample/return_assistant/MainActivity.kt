package dev.sample.return_assistant

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var lateNotice: LateNotice? = null
    private var connection: Connection? = null
    private var sound: Sound? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        openLikeLink(intent)
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        openLikeLink(intent)
        super.onNewIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        lateNotice = LateNotice(this, messenger)
        connection = Connection(applicationContext, messenger)
        sound = Sound(applicationContext, messenger)
    }

    // 화면이 닫히면 Dart가 그만 듣는다고 알리지 못해 여기서 멈춘다.
    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        connection?.stop()
        sound?.release()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        lateNotice?.answered(requestCode, grantResults)
    }

    // 푸시를 누르면 구글이 `link`를 덧붙여 앱을 연다. 링크 자리에 옮기면
    // Flutter가 QR 링크와 똑같이 라우터에 넘긴다. 다른 앱도 붙일 수 있는
    // 값이라 어느 화면을 열지는 lib/app/landing.dart가 거른다.
    private fun openLikeLink(intent: Intent) {
        val link = intent.getStringExtra("link") ?: return
        if (intent.data == null) intent.data = Uri.parse(link)
    }
}
