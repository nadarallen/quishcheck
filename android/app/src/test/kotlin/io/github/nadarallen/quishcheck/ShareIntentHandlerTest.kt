package io.github.nadarallen.quishcheck

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ShareIntentHandlerTest {
    @Test
    fun `text plain extracts EXTRA_TEXT`() {
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "text/plain",
            text = "https://example.test/login",
            subject = "Ignored subject",
        ) as ShareResult.Text

        assertEquals("https://example.test/login", result.text)
        assertFalse(result.truncated)
    }

    @Test
    fun `falls back to subject`() {
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "text/plain",
            text = null,
            subject = "https://example.test/from-subject",
        ) as ShareResult.Text

        assertEquals("https://example.test/from-subject", result.text)
        assertFalse(result.truncated)
    }

    @Test
    fun `truncates and flags`() {
        val longText = "a".repeat(ShareIntentHandler.MAX_TEXT_LENGTH + 50)
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "text/plain",
            text = longText,
            subject = null,
        ) as ShareResult.Text

        assertEquals(ShareIntentHandler.MAX_TEXT_LENGTH, result.text.length)
        assertTrue(result.truncated)
    }

    @Test
    fun `unsupported mime yields error`() {
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "image/png",
            text = null,
            subject = null,
        ) as ShareResult.Error

        assertEquals("unsupported_mime", result.error)
    }

    @Test
    fun `blank text and blank subject yield unreadable`() {
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "text/plain",
            text = "   ",
            subject = "",
        ) as ShareResult.Error

        assertEquals("unreadable", result.error)
    }

    @Test
    fun `surrogate pair at limit is not split`() {
        val prefix = "a".repeat(ShareIntentHandler.MAX_TEXT_LENGTH - 1)
        val emoji = "\uD83D\uDE00"
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "text/plain",
            text = prefix + emoji + "tail",
            subject = null,
        ) as ShareResult.Text

        assertEquals(ShareIntentHandler.MAX_TEXT_LENGTH - 1, result.text.length)
        assertTrue(result.truncated)
    }

    @Test
    fun `type with parameter is accepted`() {
        val result = ShareIntentHandler.parse(
            action = "android.intent.action.SEND",
            type = "Text/Plain; charset=utf-8",
            text = "https://example.test/",
            subject = null,
        ) as ShareResult.Text

        assertEquals("https://example.test/", result.text)
        assertFalse(result.truncated)
    }

    @Test
    fun `null action returns null`() {
        val result = ShareIntentHandler.parse(
            action = null,
            type = "text/plain",
            text = "https://example.test/",
            subject = null,
        )

        assertNull(result)
    }
}
