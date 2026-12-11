package com.zafront.sekai_player

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.Executors

class AudioPlaybackService : Service() {
    companion object {
        private const val CHANNEL_ID = "sekai_playback_channel"
        private const val NOTIFICATION_ID = 1001

        const val ACTION_UPDATE = "com.zafront.sekai_player.ACTION_UPDATE"
        const val ACTION_PLAY_PAUSE = "com.zafront.sekai_player.ACTION_PLAY_PAUSE"
        const val ACTION_REWIND = "com.zafront.sekai_player.ACTION_REWIND"
        const val ACTION_FORWARD = "com.zafront.sekai_player.ACTION_FORWARD"

        @Volatile
        var onMediaAction: ((String, Long?) -> Unit)? = null
    }

    private var mediaSession: MediaSession? = null
    private val artExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    private var currentTitle: String = "SEKAI Player"
    private var currentArtist: String = "Project SEKAI"
    private var currentCoverUrl: String? = null
    private var currentArtBitmap: Bitmap? = null
    private var currentIsPlaying: Boolean = false
    private var currentPositionMs: Long = 0L
    private var currentDurationMs: Long = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        mediaSession = MediaSession(this, "SekaiPlayerMediaSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    dispatchAction("play", null)
                }

                override fun onPause() {
                    dispatchAction("pause", null)
                }

                override fun onSkipToPrevious() {
                    dispatchAction("rewind", null)
                }

                override fun onSkipToNext() {
                    dispatchAction("forward", null)
                }

                override fun onSeekTo(pos: Long) {
                    dispatchAction("seekTo", pos)
                }

                override fun onStop() {
                    dispatchAction("pause", null)
                }
            })
            isActive = true
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY_PAUSE -> {
                dispatchAction("togglePlayPause", null)
                return START_STICKY
            }
            ACTION_REWIND -> {
                dispatchAction("rewind", null)
                return START_STICKY
            }
            ACTION_FORWARD -> {
                dispatchAction("forward", null)
                return START_STICKY
            }
        }

        if (intent != null) {
            currentTitle = intent.getStringExtra("title") ?: currentTitle
            currentArtist = intent.getStringExtra("artist") ?: currentArtist
            currentIsPlaying = intent.getBooleanExtra("isPlaying", currentIsPlaying)
            currentPositionMs = intent.getLongExtra("positionMs", currentPositionMs)
            currentDurationMs = intent.getLongExtra("durationMs", currentDurationMs)

            val newCoverUrl = intent.getStringExtra("coverUrl")
            if (!newCoverUrl.isNullOrEmpty() && newCoverUrl != currentCoverUrl) {
                currentCoverUrl = newCoverUrl
                currentArtBitmap = null
                fetchCoverArt(newCoverUrl)
            }
        }

        updateSessionAndNotification()
        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        if (!currentIsPlaying) {
            stopSelf()
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        mediaSession?.isActive = false
        mediaSession?.release()
        mediaSession = null
        artExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun dispatchAction(action: String, posMs: Long?) {
        mainHandler.post {
            onMediaAction?.invoke(action, posMs)
        }
    }

    private fun fetchCoverArt(urlStr: String) {
        artExecutor.execute {
            try {
                val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                    connectTimeout = 12000
                    readTimeout = 12000
                    instanceFollowRedirects = true
                }
                if (conn.responseCode in 200..299) {
                    val bmp = conn.inputStream.use { BitmapFactory.decodeStream(it) }
                    conn.disconnect()
                    if (bmp != null) {
                        mainHandler.post {
                            if (currentCoverUrl == urlStr) {
                                currentArtBitmap = bmp
                                updateSessionAndNotification()
                            }
                        }
                    }
                } else {
                    conn.disconnect()
                }
            } catch (_: Exception) {
                // Ignore artwork fetch failures; notification still works without bitmap
            }
        }
    }

    private fun updateSessionAndNotification() {
        val session = mediaSession ?: return

        val metaBuilder = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, currentTitle)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, currentArtist)
            .putLong(MediaMetadata.METADATA_KEY_DURATION, currentDurationMs)
        currentArtBitmap?.let { bmp ->
            metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, bmp)
            metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_ART, bmp)
            metaBuilder.putBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON, bmp)
        }
        session.setMetadata(metaBuilder.build())

        val actions = PlaybackState.ACTION_PLAY or
            PlaybackState.ACTION_PAUSE or
            PlaybackState.ACTION_PLAY_PAUSE or
            PlaybackState.ACTION_SEEK_TO or
            PlaybackState.ACTION_SKIP_TO_PREVIOUS or
            PlaybackState.ACTION_SKIP_TO_NEXT or
            PlaybackState.ACTION_STOP

        val state = PlaybackState.Builder()
            .setActions(actions)
            .setState(
                if (currentIsPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                currentPositionMs,
                if (currentIsPlaying) 1.0f else 0.0f
            )
            .build()
        session.setPlaybackState(state)

        val notification = buildNotification(session)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun serviceActionIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, AudioPlaybackService::class.java).apply {
            this.action = action
        }
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getService(this, requestCode, intent, flags)
    }

    private fun buildNotification(session: MediaSession): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            this.flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            this,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val rewindAction = Notification.Action.Builder(
            android.R.drawable.ic_media_rew,
            "Rewind",
            serviceActionIntent(ACTION_REWIND, 1)
        ).build()

        val playPauseAction = Notification.Action.Builder(
            if (currentIsPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
            if (currentIsPlaying) "Pause" else "Play",
            serviceActionIntent(ACTION_PLAY_PAUSE, 2)
        ).build()

        val forwardAction = Notification.Action.Builder(
            android.R.drawable.ic_media_ff,
            "Forward",
            serviceActionIntent(ACTION_FORWARD, 3)
        ).build()

        val mediaStyle = Notification.MediaStyle()
            .setMediaSession(session.sessionToken)
            .setShowActionsInCompactView(0, 1, 2)

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        builder
            .setContentTitle(currentTitle)
            .setContentText(currentArtist)
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentIntent(contentPending)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(currentIsPlaying)
            .addAction(rewindAction)
            .addAction(playPauseAction)
            .addAction(forwardAction)
            .setStyle(mediaStyle)

        currentArtBitmap?.let { builder.setLargeIcon(it) }

        return builder.build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "SEKAI Playback",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager?.createNotificationChannel(channel)
        }
    }
}
