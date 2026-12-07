package com.snipz.snipz

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.system.Os
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val storedWallpaper get() = File(noBackupFilesDir, "wallpaper-studio/wallpaper.jpg")
    private var wallpaperPicker: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "snipz/wallpaper_studio")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "current" -> result.success(storedWallpaper.takeIf { it.isFile }?.absolutePath)
                    "pick" -> pickWallpaper(result)
                    "remove" -> {
                        if (storedWallpaper.exists() && !storedWallpaper.delete()) {
                            result.error("REMOVE", "Could not remove the wallpaper.", null)
                        } else {
                            result.success(null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun pickWallpaper(result: MethodChannel.Result) {
        if (wallpaperPicker != null) {
            result.error("BUSY", "The wallpaper picker is already open.", null)
            return
        }
        wallpaperPicker = result
        val opened = runCatching {
            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "image/*"
            }, WALLPAPER_REQUEST)
        }.isSuccess
        if (!opened) {
            wallpaperPicker = null
            result.error("PICKER", "Could not open the wallpaper picker.", null)
        }
    }

    @Deprecated("Result callback for FlutterActivity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != WALLPAPER_REQUEST) return
        val result = wallpaperPicker ?: return
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            wallpaperPicker = null
            result.success(null)
            return
        }
        wallpaperWorker.execute {
            val saved = runCatching { saveWallpaper(uri) }.isSuccess
            runOnUiThread {
                wallpaperPicker = null
                if (saved) result.success(storedWallpaper.absolutePath)
                else result.error("IMAGE", "Could not read or store this image.", null)
            }
        }
    }

    private fun saveWallpaper(uri: Uri) {
        if (uri.scheme != "content") throw IOException("Expected selected content.")
        val folder = storedWallpaper.parentFile ?: throw IOException("Missing wallpaper directory.")
        if (!folder.isDirectory && !folder.mkdirs()) throw IOException("Could not create directory.")
        val source = File.createTempFile("source-", ".image", folder)
        val output = File.createTempFile("output-", ".jpg", folder)
        try {
            contentResolver.openInputStream(uri)?.use { input ->
                source.outputStream().use { stream ->
                    val buffer = ByteArray(32 * 1024)
                    var total = 0L
                    while (true) {
                        val read = input.read(buffer)
                        if (read < 0) break
                        total += read
                        if (total > MAX_INPUT_BYTES) throw IOException("Image is too large.")
                        stream.write(buffer, 0, read)
                    }
                }
            } ?: throw IOException("Could not read image.")
            val bitmap = loadWallpaper(source)
            try {
                output.outputStream().use { stream ->
                    if (!bitmap.compress(Bitmap.CompressFormat.JPEG, 88, stream)) {
                        throw IOException("Could not encode image.")
                    }
                    stream.fd.sync()
                }
            } finally {
                bitmap.recycle()
            }
            // Atomic replacement preserves the previous image if decoding fails.
            Os.rename(output.absolutePath, storedWallpaper.absolutePath)
        } finally {
            source.delete()
            output.delete()
        }
    }

    private fun loadWallpaper(file: File): Bitmap {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            return ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val scale = minOf(1.0, MAX_SIDE.toDouble() / maxOf(info.size.width, info.size.height))
                decoder.setTargetSize(
                    maxOf(1, (info.size.width * scale).toInt()),
                    maxOf(1, (info.size.height * scale).toInt())
                )
            }
        }

        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.absolutePath, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) throw IOException("Unsupported image.")
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / sample > MAX_SIDE) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val bitmap = BitmapFactory.decodeFile(file.absolutePath, options)
            ?: throw IOException("Could not decode image.")
        val orientation = runCatching {
            ExifInterface(file.absolutePath).getAttributeInt(
                ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL
            )
        }.getOrDefault(ExifInterface.ORIENTATION_NORMAL)
        val transform = Matrix().apply {
            when (orientation) {
                ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> setScale(-1f, 1f)
                ExifInterface.ORIENTATION_ROTATE_180 -> setRotate(180f)
                ExifInterface.ORIENTATION_FLIP_VERTICAL -> setScale(1f, -1f)
                ExifInterface.ORIENTATION_TRANSPOSE -> {
                    setRotate(90f)
                    postScale(-1f, 1f)
                }
                ExifInterface.ORIENTATION_ROTATE_90 -> setRotate(90f)
                ExifInterface.ORIENTATION_TRANSVERSE -> {
                    setRotate(270f)
                    postScale(-1f, 1f)
                }
                ExifInterface.ORIENTATION_ROTATE_270 -> setRotate(270f)
            }
        }
        if (transform.isIdentity) return bitmap
        val oriented = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, transform, true)
        if (oriented !== bitmap) bitmap.recycle()
        return oriented
    }

    private companion object {
        const val WALLPAPER_REQUEST = 4721
        const val MAX_SIDE = 2048
        const val MAX_INPUT_BYTES = 32L * 1024 * 1024
        val wallpaperWorker = Executors.newSingleThreadExecutor()
    }
}
