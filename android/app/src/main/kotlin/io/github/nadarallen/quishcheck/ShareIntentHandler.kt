package io.github.nadarallen.quishcheck

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.util.UUID

/**
 * Pure-Kotlin parser for Android `ACTION_SEND` share intents.
 *
 * Kept free of Android framework types so JVM unit tests run without Robolectric.
 */
sealed class ShareResult {
    abstract fun toMap(): Map<String, Any>

    data class Text(
        val text: String,
        val truncated: Boolean,
    ) : ShareResult() {
        override fun toMap(): Map<String, Any> = mapOf(
            "kind" to "text",
            "text" to text,
            "truncated" to truncated,
        )
    }

    data class Image(
        val path: String,
        val mime: String,
    ) : ShareResult() {
        override fun toMap(): Map<String, Any> = mapOf(
            "kind" to "image",
            "path" to path,
            "mime" to mime,
        )
    }

    data class Error(
        val error: String,
    ) : ShareResult() {
        override fun toMap(): Map<String, Any> = mapOf(
            "kind" to "error",
            "error" to error,
        )
    }
}

object ShareIntentHandler {
    const val MAX_TEXT_LENGTH = 4096
    private const val ACTION_SEND = "android.intent.action.SEND"

    fun normalizeMime(type: String?): String? =
        type?.substringBefore(';')?.trim()?.lowercase()

    fun isImageMime(mime: String?): Boolean =
        mime != null && mime.startsWith("image/")

    fun extensionForMime(mime: String): String = when (mime) {
        "image/png" -> "png"
        "image/jpeg", "image/jpg" -> "jpg"
        "image/webp" -> "webp"
        else -> "img"
    }

    fun isAllowedShareUri(
        scheme: String?,
        authority: String?,
        ownAuthority: String,
    ): Boolean {
        if (!scheme.equals("content", ignoreCase = true)) {
            return false
        }
        if (authority.isNullOrBlank()) {
            return false
        }
        val host = authority.substringAfterLast('@')
        if (host.isBlank()) {
            return false
        }
        if (host.equals(ownAuthority, ignoreCase = true)) {
            return false
        }
        if (host.startsWith("$ownAuthority.", ignoreCase = true)) {
            return false
        }
        return true
    }

    fun parse(
        action: String?,
        type: String?,
        text: String?,
        subject: String?,
    ): ShareResult? {
        if (action != ACTION_SEND) {
            return null
        }

        val mime = normalizeMime(type)
        if (mime != "text/plain") {
            return ShareResult.Error("unsupported_mime")
        }

        val candidate = if (!text.isNullOrBlank()) text else subject
        if (candidate.isNullOrBlank()) {
            return ShareResult.Error("unreadable")
        }

        if (candidate.length <= MAX_TEXT_LENGTH) {
            return ShareResult.Text(text = candidate, truncated = false)
        }

        // Never split a UTF-16 surrogate pair at the truncation boundary.
        var end = MAX_TEXT_LENGTH
        if (Character.isHighSurrogate(candidate[end - 1])) {
            end -= 1
        }
        return ShareResult.Text(
            text = candidate.substring(0, end),
            truncated = true,
        )
    }
}

/**
 * File-cache operations for shared images, kept pure-JVM for unit testing.
 */
object ShareCache {
    const val MAX_IMAGE_BYTES = 10 * 1024 * 1024
    const val STALE_AGE_MS = 60 * 60 * 1000L
    private const val BUFFER_SIZE = 8192

    fun copyToCache(
        cacheDir: File,
        mime: String,
        openStream: () -> InputStream?,
    ): ShareResult {
        val shareDir = File(cacheDir, "share")
        if (!shareDir.exists() && !shareDir.mkdirs()) {
            return ShareResult.Error("unreadable")
        }
        val ext = ShareIntentHandler.extensionForMime(mime)
        val target = File(shareDir, "${UUID.randomUUID()}.$ext")
        try {
            val input = openStream() ?: return ShareResult.Error("unreadable")
            input.use { stream ->
                FileOutputStream(target).use { output ->
                    val buffer = ByteArray(BUFFER_SIZE)
                    var total = 0
                    while (true) {
                        val read = stream.read(buffer)
                        if (read == -1) break
                        if (total + read > MAX_IMAGE_BYTES) {
                            output.close()
                            target.delete()
                            return ShareResult.Error("too_large")
                        }
                        output.write(buffer, 0, read)
                        total += read
                    }
                }
            }
            return ShareResult.Image(path = target.absolutePath, mime = mime)
        } catch (_: Exception) {
            target.delete()
            return ShareResult.Error("unreadable")
        }
    }

    fun discardFile(cacheDir: File, path: String?): Boolean {
        if (path.isNullOrBlank()) return false
        return try {
            val shareDir = File(cacheDir, "share").canonicalFile
            val target = File(path).canonicalFile
            val prefix = if (shareDir.path.endsWith(File.separator)) {
                shareDir.path
            } else {
                shareDir.path + File.separator
            }
            if (!target.path.startsWith(prefix)) return false
            if (!target.isFile) return false
            target.delete()
        } catch (_: IOException) {
            false
        }
    }

    fun deleteStaleFiles(
        cacheDir: File,
        nowMs: Long = System.currentTimeMillis(),
        activePath: String? = null,
    ) {
        val shareDir = File(cacheDir, "share")
        if (!shareDir.isDirectory) return
        val files = shareDir.listFiles() ?: return
        for (file in files) {
            if (file.isFile &&
                file.absolutePath != activePath &&
                nowMs - file.lastModified() > STALE_AGE_MS
            ) {
                file.delete()
            }
        }
    }
}

/**
 * Coordinates initial and streamed share payloads across async image copying.
 */
class ShareInbox {
    private var initialAsked = false
    private var pendingInitialShare: Map<String, Any>? = null
    private var pendingStreamShare: Map<String, Any>? = null
    private var streamListener: ((Map<String, Any>) -> Unit)? = null

    fun takeInitialShare(): Map<String, Any>? {
        initialAsked = true
        val share = pendingInitialShare
        pendingInitialShare = null
        return share
    }

    fun deliver(payload: Map<String, Any>, isInitial: Boolean) {
        if (isInitial && !initialAsked) {
            pendingInitialShare = payload
            return
        }
        val listener = streamListener
        if (listener != null) {
            listener(payload)
        } else {
            pendingStreamShare = payload
        }
    }

    fun setStreamListener(listener: ((Map<String, Any>) -> Unit)?) {
        streamListener = listener
        val pending = pendingStreamShare
        if (pending != null && listener != null) {
            pendingStreamShare = null
            listener(pending)
        }
    }
}
