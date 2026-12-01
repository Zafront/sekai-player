package com.zafront.sekai_player

import android.Manifest
import android.app.PictureInPictureParams
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Rational
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val channelName = "sekai_player/native"
    private val httpExecutor = Executors.newCachedThreadPool()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        channel = methodChannel

        AudioPlaybackService.onMediaAction = { action, posMs ->
            mainHandler.post {
                channel?.invokeMethod(
                    "mediaAction",
                    mapOf("action" to action, "positionMs" to posMs)
                )
            }
        }

        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "enterPip" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val params = PictureInPictureParams.Builder()
                            .setAspectRatio(Rational(16, 9))
                            .build()
                        enterPictureInPictureMode(params)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "updateMediaNotification", "startForegroundAudio" -> {
                    ensureNotificationPermission()
                    val title = call.argument<String>("title") ?: "SEKAI Player"
                    val artist = call.argument<String>("artist") ?: "Project SEKAI"
                    val coverUrl = call.argument<String>("coverUrl")
                    val isPlaying = call.argument<Boolean>("isPlaying") ?: true
                    val positionMs = (call.argument<Number>("positionMs") ?: 0).toLong()
                    val durationMs = (call.argument<Number>("durationMs") ?: 0).toLong()

                    val intent = Intent(this, AudioPlaybackService::class.java).apply {
                        action = AudioPlaybackService.ACTION_UPDATE
                        putExtra("title", title)
                        putExtra("artist", artist)
                        putExtra("coverUrl", coverUrl)
                        putExtra("isPlaying", isPlaying)
                        putExtra("positionMs", positionMs)
                        putExtra("durationMs", durationMs)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(intent)
                    } else {
                        startService(intent)
                    }
                    result.success(true)
                }
                "stopForegroundAudio" -> {
                    stopService(Intent(this, AudioPlaybackService::class.java))
                    result.success(true)
                }
                "httpRequest" -> {
                    val method = call.argument<String>("method") ?: "GET"
                    val urlStr = call.argument<String>("url") ?: ""
                    @Suppress("UNCHECKED_CAST")
                    val headers = call.argument<Map<String, String>>("headers") ?: emptyMap()
                    val body = call.argument<String>("body")
                    val timeoutMs = call.argument<Int>("timeoutMs") ?: 20000

                    httpExecutor.execute {
                        try {
                            val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                                requestMethod = method
                                connectTimeout = timeoutMs
                                readTimeout = timeoutMs
                                instanceFollowRedirects = true
                                doInput = true
                                for ((k, v) in headers) {
                                    setRequestProperty(k, v)
                                }
                                if (body != null && (method == "POST" || method == "PUT")) {
                                    doOutput = true
                                    outputStream.use { os ->
                                        os.write(body.toByteArray(Charsets.UTF_8))
                                    }
                                }
                            }
                            val code = conn.responseCode
                            val stream = if (code in 200..399) conn.inputStream else conn.errorStream
                            val bytes = if (stream != null) {
                                stream.use { input ->
                                    val out = ByteArrayOutputStream()
                                    val buf = ByteArray(8192)
                                    var n: Int
                                    while (input.read(buf).also { n = it } != -1) {
                                        out.write(buf, 0, n)
                                    }
                                    out.toByteArray()
                                }
                            } else {
                                ByteArray(0)
                            }
                            val location = conn.getHeaderField("Location")
                            val finalUrl = conn.url?.toString() ?: urlStr
                            conn.disconnect()

                            mainHandler.post {
                                result.success(
                                    mapOf(
                                        "statusCode" to code,
                                        "bodyBytes" to bytes,
                                        "location" to location,
                                        "finalUrl" to finalUrl
                                    )
                                )
                            }
                        } catch (e: Exception) {
                            mainHandler.post {
                                result.error("HTTP_ERROR", "${e.javaClass.simpleName}: ${e.message}", null)
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun ensureNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1002)
            }
        }
    }

    override fun onDestroy() {
        AudioPlaybackService.onMediaAction = null
        channel = null
        super.onDestroy()
    }
}
