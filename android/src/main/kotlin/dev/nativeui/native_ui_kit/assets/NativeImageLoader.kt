package dev.nativeui.native_ui_kit.assets

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.util.LruCache
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import dev.nativeui.native_ui_kit.bridge.WireImageKind
import dev.nativeui.native_ui_kit.bridge.WireImageSource
import io.flutter.FlutterInjector
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/** Loads, scales down, and caches images for one Flutter engine. */
class NativeImageLoader {
    private val lazyCache = lazy {
        object : LruCache<String, Bitmap>(CACHE_KB) {
            override fun sizeOf(key: String, value: Bitmap) = (value.allocationByteCount / 1024).coerceAtLeast(1)
        }
    }
    private val cache by lazyCache

    fun clear() {
        if (lazyCache.isInitialized()) cache.evictAll()
    }

    /** Returns null when the image cannot be loaded. */
    suspend fun load(context: Context, source: WireImageSource): ImageBitmap? {
        val key = source.path?.let { "${source.kind}:$it" }
        key?.let { cache.get(it) }?.let { return it.asImageBitmap() }
        return withContext(Dispatchers.IO) {
            try {
                val bytes = when (source.kind) {
                    WireImageKind.MEMORY -> source.bytes
                    WireImageKind.ASSET -> readAsset(context, source.path.orEmpty())
                    WireImageKind.FILE -> File(source.path.orEmpty()).takeIf { it.length() <= MAX_BYTES }?.readBytes()
                    WireImageKind.NETWORK -> download(source.path.orEmpty())
                }
                bytes?.let(::decode)?.also { if (key != null) cache.put(key, it) }?.asImageBitmap()
            } catch (cancelled: CancellationException) {
                throw cancelled
            } catch (_: IOException) {
                null
            } catch (_: SecurityException) {
                null
            }
        }
    }

    private fun readAsset(context: Context, name: String): ByteArray? {
        val folder = name.substringBeforeLast('/', "").let { if (it.isEmpty()) "" else "$it/" }
        val file = name.substringAfterLast('/')
        // Prefer Flutter's variants for dense screens.
        for (variant in listOf("3.0x/", "2.0x/", "")) {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset("$folder$variant$file")
            try {
                return context.assets.open(key).use { it.readBytes() }
            } catch (_: IOException) {
                continue
            }
        }
        return null
    }

    private fun download(url: String): ByteArray? {
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = 15_000
        connection.readTimeout = 15_000
        try {
            if (connection.responseCode != HttpURLConnection.HTTP_OK) return null
            val output = ByteArrayOutputStream()
            val buffer = ByteArray(16 * 1024)
            connection.inputStream.use { input ->
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    if (output.size() + count > MAX_BYTES) return null
                    output.write(buffer, 0, count)
                }
            }
            return output.toByteArray()
        } finally {
            connection.disconnect()
        }
    }

    private fun decode(bytes: ByteArray): Bitmap? {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        var sample = 1
        while (maxOf(options.outWidth, options.outHeight) / sample > MAX_PIXELS) sample *= 2
        options.inJustDecodeBounds = false
        options.inSampleSize = sample
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
    }

    private companion object {
        const val CACHE_KB = 32 * 1024
        const val MAX_BYTES = 32 * 1024 * 1024
        const val MAX_PIXELS = 2048
    }
}
