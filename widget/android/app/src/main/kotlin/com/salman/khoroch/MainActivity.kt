package com.salman.khoroch

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import kotlin.math.abs

// Copied into the CI scaffold from widget/android/... (see workflow).
// Profile-pic gallery pick without the image_picker plugin, whose
// Android lint crashed the release build (#153).
class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Ask for 90 Hz before Flutter's first frame so the
        // splash already runs at the requested rate.
        request90Hz()
        super.onCreate(savedInstanceState)
        request90Hz()
    }

    override fun onResume() {
        super.onResume()
        // Some OEMs drop the preference when the app is
        // backgrounded; re-apply it on every resume.
        request90Hz()
    }

    // Salman v10.3.2: Baksho runs at 90 fps. His Helio 150 is
    // stable at 90 and drops frames at 120, so request the
    // supported display mode closest to 90 Hz (same idea as
    // FlutterDisplayMode), never the 120 Hz mode. This is a
    // preference: the system may still override it (battery
    // saver, thermal limits, user refresh-rate setting).
    private fun request90Hz() {
        try {
            val currentDisplay = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                getDisplay()
            } else {
                @Suppress("DEPRECATION")
                windowManager.defaultDisplay
            } ?: return
            val modes = currentDisplay.supportedModes
            // Closest to 90 Hz within a small tolerance; if two
            // modes tie, prefer the higher resolution.
            val target = modes
                .filter { it.refreshRate in 85f..95f }
                .minWithOrNull(
                    compareBy(
                        { abs(it.refreshRate - TARGET_HZ) },
                        { -(it.physicalWidth.toLong() * it.physicalHeight) }
                    )
                )
            val attrs = window.attributes
            if (target != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    attrs.preferredDisplayModeId = target.modeId
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    // Pre-API-34 this must be a supported rate,
                    // which target.refreshRate is by construction.
                    attrs.preferredRefreshRate = target.refreshRate
                }
            } else if (Build.VERSION.SDK_INT >= 34) {
                // No ~90 Hz mode: from API 34 any intended rate
                // is allowed and the OS picks the best match.
                attrs.preferredRefreshRate = TARGET_HZ
            } else {
                // No ~90 Hz mode on an older Android: leave the
                // system default rather than forcing 60/120.
                return
            }
            window.attributes = attrs
        } catch (e: Exception) {
            // Refresh-rate preference is best-effort only; never
            // let it stop the app from opening.
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khoroch/profile_pic")
            .setMethodCallHandler { call, result ->
                if (call.method == "pickImage") {
                    if (pendingResult != null) {
                        result.error("busy", "A pick is already in progress", null)
                    } else {
                        pendingResult = result
                        val intent = Intent(Intent.ACTION_PICK).apply { type = "image/*" }
                        startActivityForResult(intent, PICK_REQUEST)
                    }
                } else {
                    result.notImplemented()
                }
            }
        // Credit card / privacy contact: open a web link in
        // the browser or Facebook app, no url_launcher plugin.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khoroch/open_url")
            .setMethodCallHandler { call, result ->
                if (call.method == "open") {
                    val url = call.argument<String>("url")
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_REQUEST) return
        val result = pendingResult ?: return
        pendingResult = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }
        try {
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                ?: throw IllegalStateException("Could not read image")
            result.success(downscale(bytes))
        } catch (e: Exception) {
            result.error("read_failed", e.message, null)
        }
    }

    // Max 512px, JPEG 80 — keeps the stored base64 small.
    private fun downscale(bytes: ByteArray): ByteArray {
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size) ?: return bytes
        val maxSide = maxOf(bitmap.width, bitmap.height)
        val scaled = if (maxSide > 512) {
            val ratio = 512f / maxSide
            Bitmap.createScaledBitmap(
                bitmap,
                (bitmap.width * ratio).toInt().coerceAtLeast(1),
                (bitmap.height * ratio).toInt().coerceAtLeast(1),
                true
            )
        } else bitmap
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 80, out)
        return out.toByteArray()
    }

    companion object {
        private const val PICK_REQUEST = 4107
        private const val TARGET_HZ = 90f
    }
}
