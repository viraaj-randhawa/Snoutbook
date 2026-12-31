package com.snoutbook.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Places.register(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
    }

    /**
     * The two channels the service sends to (round 7): "nearby" for a dog added
     * or seen near you, "dogs" for your own dog scanned. Each can be silenced
     * on its own in the phone's settings. Creating an existing channel only
     * changes its name and description, so this runs on every start and the
     * names follow the phone's language.
     */
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel(
                "nearby",
                getString(R.string.channel_nearby),
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply { description = getString(R.string.channel_nearby_note) },
        )
        manager.createNotificationChannel(
            NotificationChannel(
                "dogs",
                getString(R.string.channel_dogs),
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply { description = getString(R.string.channel_dogs_note) },
        )
    }
}
