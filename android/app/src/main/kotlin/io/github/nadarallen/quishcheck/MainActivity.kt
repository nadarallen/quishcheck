package io.github.nadarallen.quishcheck

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger

class MainActivity : FlutterActivity() {
    private val shareInbox = ShareInbox()
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val shareGeneration = AtomicInteger(0)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ioExecutor.execute {
            ShareCache.deleteStaleFiles(cacheDir)
        }
        // Do not re-consume an old share after rotation or launch from recents.
        if (savedInstanceState == null && !isLaunchedFromHistory(intent)) {
            handleShareIntent(intent, isInitial = true)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (isLaunchedFromHistory(intent)) {
            return
        }
        handleShareIntent(intent, isInitial = false)
    }

    override fun onDestroy() {
        ioExecutor.shutdownNow()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialShare" -> {
                    result.success(shareInbox.takeInitialShare())
                }
                "discardFile" -> {
                    val path = call.argument<String>("path")
                    result.success(ShareCache.discardFile(cacheDir, path))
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
                    shareInbox.setStreamListener(
                        if (events != null) { payload -> events.success(payload) } else null,
                    )
                }

                override fun onCancel(arguments: Any?) {
                    shareInbox.setStreamListener(null)
                }
            },
        )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        shareInbox.setStreamListener(null)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun isLaunchedFromHistory(intent: Intent?): Boolean {
        if (intent == null) return false
        return (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0
    }

    private fun handleShareIntent(intent: Intent?, isInitial: Boolean) {
        if (intent == null || intent.action != Intent.ACTION_SEND) return
        val generation = shareGeneration.incrementAndGet()
        val mime = ShareIntentHandler.normalizeMime(intent.type)
        if (ShareIntentHandler.isImageMime(mime)) {
            val uri = getStreamUri(intent)
            if (uri == null ||
                !ShareIntentHandler.isAllowedShareUri(uri.scheme, uri.authority, packageName)
            ) {
                deliverShare(ShareResult.Error("unreadable").toMap(), isInitial)
                return
            }
            val safeMime = mime ?: "image/*"
            ioExecutor.execute {
                val result = ShareCache.copyToCache(cacheDir, safeMime) {
                    contentResolver.openInputStream(uri)
                }
                mainHandler.post {
                    if (shareGeneration.get() != generation) {
                        if (result is ShareResult.Image) {
                            ShareCache.discardFile(cacheDir, result.path)
                        }
                        return@post
                    }
                    deliverShare(result.toMap(), isInitial)
                }
            }
            return
        }

        val payload = extractTextShare(intent)?.toMap() ?: return
        deliverShare(payload, isInitial)
    }

    private fun deliverShare(payload: Map<String, Any>, isInitial: Boolean) {
        shareInbox.deliver(payload, isInitial)
    }

    @Suppress("DEPRECATION")
    private fun getStreamUri(intent: Intent): Uri? = try {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
    } catch (_: Throwable) {
        null
    }

    private fun extractTextShare(intent: Intent): ShareResult? {
        val text: String?
        val subject: String?
        try {
            text = intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString()
            subject = intent.getCharSequenceExtra(Intent.EXTRA_SUBJECT)?.toString()
        } catch (_: Throwable) {
            return ShareResult.Error("unreadable")
        }
        return ShareIntentHandler.parse(
            action = intent.action,
            type = intent.type,
            text = text,
            subject = subject,
        )
    }

    companion object {
        private const val METHOD_CHANNEL = "quishcheck/share/v1"
        private const val EVENT_CHANNEL = "quishcheck/share/events/v1"
    }
}
