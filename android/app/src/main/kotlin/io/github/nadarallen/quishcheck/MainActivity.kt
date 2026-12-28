package io.github.nadarallen.quishcheck

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingInitialShare: Map<String, Any>? = null
    private var pendingStreamShare: Map<String, Any>? = null
    private var eventSink: EventChannel.EventSink? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Do not re-consume an old share after rotation or launch from recents.
        if (savedInstanceState == null && !isLaunchedFromHistory(intent)) {
            pendingInitialShare = extractShare(intent)?.toMap()
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isLaunchedFromHistory(intent)) {
            return
        }
        val payload = extractShare(intent)?.toMap() ?: return
        val sink = eventSink
        if (sink != null) {
            sink.success(payload)
        } else {
            pendingStreamShare = payload
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialShare" -> {
                    val share = pendingInitialShare
                    pendingInitialShare = null
                    result.success(share)
                }
                "discardFile" -> {
                    result.success(false)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL,
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    val pending = pendingStreamShare
                    if (pending != null && events != null) {
                        pendingStreamShare = null
                        events.success(pending)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            },
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        eventSink = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun isLaunchedFromHistory(intent: Intent?): Boolean {
        if (intent == null) return false
        return (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
    }

    private fun extractShare(intent: Intent?): ShareResult? {
        if (intent == null) return null
        val action = intent.action
        if (action != Intent.ACTION_SEND) return null
        val type = intent.type
        val text: String?
        val subject: String?
        try {
            text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
            subject = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()
        } catch (_: Throwable) {
            return ShareResult.Error("unreadable")
        }
        return ShareIntentHandler.parse(
            action = action,
            type = type,
            text = text,
            subject = subject,
        )
    }

    companion object {
        private const val METHOD_CHANNEL = "quishcheck/share/v1"
        private const val EVENT_CHANNEL = "quishcheck/share/events/v1"
    }
}
