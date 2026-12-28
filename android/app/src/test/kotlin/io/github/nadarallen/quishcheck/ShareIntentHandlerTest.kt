package io.github.nadarallen.quishcheck

import java.io.ByteArrayInputStream
import java.io.File
import java.nio.file.Files
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class ShareIntentHandlerTest {
    @get:Rule
    val tempFolder = TemporaryFolder()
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

    @Test
    fun `exactly 10MB passes`() {
        val cacheDir = tempFolder.newFolder("cache")
        val data = ByteArray(ShareCache.MAX_IMAGE_BYTES) { 1 }
        val result = ShareCache.copyToCache(cacheDir, "image/png") {
            ByteArrayInputStream(data)
        } as ShareResult.Image

        val file = File(result.path)
        assertTrue(file.exists())
        assertTrue(file.name.endsWith(".png"))
        assertEquals(ShareCache.MAX_IMAGE_BYTES.toLong(), file.length())
    }

    @Test
    fun `image over 10MB rejected`() {
        val cacheDir = tempFolder.newFolder("cache")
        val data = ByteArray(ShareCache.MAX_IMAGE_BYTES + 1) { 1 }
        val result = ShareCache.copyToCache(cacheDir, "image/jpeg") {
            ByteArrayInputStream(data)
        } as ShareResult.Error

        assertEquals("too_large", result.error)
        val shareDir = File(cacheDir, "share")
        assertTrue(shareDir.listFiles()?.isEmpty() ?: true)
    }

    @Test
    fun `file and own authority refused`() {
        assertFalse(
            ShareIntentHandler.isAllowedShareUri("file", null, "io.github.nadarallen.quishcheck"),
        )
        assertFalse(
            ShareIntentHandler.isAllowedShareUri(
                "content",
                "io.github.nadarallen.quishcheck",
                "io.github.nadarallen.quishcheck",
            ),
        )
        assertTrue(
            ShareIntentHandler.isAllowedShareUri(
                "content",
                "com.other.app.provider",
                "io.github.nadarallen.quishcheck",
            ),
        )
    }

    @Test
    fun `discard refuses path outside share cache`() {
        val cacheDir = tempFolder.newFolder("cache")
        val outside = File(cacheDir, "outside.png").apply { writeText("x") }
        assertFalse(ShareCache.discardFile(cacheDir, outside.absolutePath))
        assertTrue(outside.exists())
    }

    @Test
    fun `discard refuses dot-dot, sibling folder and symlink`() {
        val cacheDir = tempFolder.newFolder("cache")
        val shareDir = File(cacheDir, "share").apply { mkdirs() }
        val siblingDir = File(cacheDir, "share-other").apply { mkdirs() }
        val siblingFile = File(siblingDir, "a.png").apply { writeText("x") }
        val outsideFile = File(cacheDir, "secret.txt").apply { writeText("s") }

        assertFalse(ShareCache.discardFile(cacheDir, File(shareDir, "../secret.txt").path))
        assertFalse(ShareCache.discardFile(cacheDir, siblingFile.absolutePath))
        assertFalse(ShareCache.discardFile(cacheDir, shareDir.absolutePath))

        val link = File(shareDir, "link.png").toPath()
        Files.createSymbolicLink(link, outsideFile.toPath())
        assertFalse(ShareCache.discardFile(cacheDir, link.toFile().absolutePath))
        assertTrue(outsideFile.exists())
    }

    @Test
    fun `stale files deleted, fresh ones kept`() {
        val cacheDir = tempFolder.newFolder("cache")
        val shareDir = File(cacheDir, "share").apply { mkdirs() }
        val now = 10_000_000L
        val stale = File(shareDir, "old.png").apply {
            writeText("old")
            setLastModified(now - ShareCache.STALE_AGE_MS - 1000L)
        }
        val fresh = File(shareDir, "new.png").apply {
            writeText("new")
            setLastModified(now - 1000L)
        }

        ShareCache.deleteStaleFiles(cacheDir, nowMs = now)
        assertFalse(stale.exists())
        assertTrue(fresh.exists())
    }

    @Test
    fun `copyToCache catches RuntimeException and deletes partial file`() {
        val cacheDir = tempFolder.newFolder("cache")
        val throwingStream = object : java.io.InputStream() {
            private var count = 0
            override fun read(): Int {
                if (count++ >= 4) throw IllegalStateException("provider crashed")
                return 0x41
            }
        }

        val result = ShareCache.copyToCache(cacheDir, "image/png") { throwingStream }
        assertEquals(ShareResult.Error("unreadable"), result)
        val shareDir = File(cacheDir, "share")
        assertTrue(shareDir.listFiles()?.isEmpty() ?: true)
    }

    @Test
    fun `isAllowedShareUri refuses user-prefixed and dotted own authority`() {
        val own = "io.github.nadarallen.quishcheck"
        assertFalse(ShareIntentHandler.isAllowedShareUri("content", "0@$own", own))
        assertFalse(ShareIntentHandler.isAllowedShareUri("content", "10@${own.uppercase()}.files", own))
        assertFalse(ShareIntentHandler.isAllowedShareUri("content", "$own.provider", own))
        assertTrue(ShareIntentHandler.isAllowedShareUri("content", "com.example.photos", own))
    }

    @Test
    fun `ShareInbox delivers initial before question once`() {
        val inbox = ShareInbox()
        val payload = mapOf("kind" to "text", "text" to "hi", "truncated" to false)
        inbox.deliver(payload, isInitial = true)

        assertEquals(payload, inbox.takeInitialShare())
        assertEquals(null, inbox.takeInitialShare())
    }

    @Test
    fun `ShareInbox delivers late initial to active listener`() {
        val inbox = ShareInbox()
        assertEquals(null, inbox.takeInitialShare())

        val received = mutableListOf<Map<String, Any>>()
        inbox.setStreamListener { received.add(it) }

        val payload = mapOf("kind" to "image", "path" to "/tmp/a.png", "mime" to "image/png")
        inbox.deliver(payload, isInitial = true)

        assertEquals(listOf(payload), received)
    }

    @Test
    fun `ShareInbox buffers late initial without listener and delivers once`() {
        val inbox = ShareInbox()
        assertEquals(null, inbox.takeInitialShare())

        val payload = mapOf("kind" to "image", "path" to "/tmp/b.png", "mime" to "image/png")
        inbox.deliver(payload, isInitial = true)

        val first = mutableListOf<Map<String, Any>>()
        inbox.setStreamListener { first.add(it) }
        assertEquals(listOf(payload), first)

        val second = mutableListOf<Map<String, Any>>()
        inbox.setStreamListener { second.add(it) }
        assertTrue(second.isEmpty())
    }
}
