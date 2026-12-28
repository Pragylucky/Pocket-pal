package com.pragylucky.pocket_pal

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.util.ArrayDeque

class MainActivity : FlutterActivity() {
    private val pendingSharedText = ArrayDeque<String>()
    private var shareChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        captureSharedText(intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        shareChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pocket_pal/shared_text")
        shareChannel?.setMethodCallHandler { call, result ->
            if (call.method == "takePendingShare") {
                result.success(pendingSharedText.pollFirst())
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureSharedText(intent)
        if (pendingSharedText.isNotEmpty()) {
            shareChannel?.invokeMethod("sharedTextAvailable", null)
        }
    }

    private fun captureSharedText(source: Intent?) {
        if (source == null || source.action != Intent.ACTION_SEND || source.type != "text/plain") return
        val text = source.getStringExtra(Intent.EXTRA_TEXT)?.trim()
        source.removeExtra(Intent.EXTRA_TEXT)
        source.action = Intent.ACTION_MAIN
        if (!text.isNullOrEmpty() && text.length <= 16000) {
            pendingSharedText.addLast(text)
        }
    }
}
