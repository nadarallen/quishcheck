package io.github.nadarallen.quishcheck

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

    fun parse(
        action: String?,
        type: String?,
        text: String?,
        subject: String?,
    ): ShareResult? {
        if (action != ACTION_SEND) {
            return null
        }

        val mime = type?.substringBefore(';')?.trim()?.lowercase()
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
