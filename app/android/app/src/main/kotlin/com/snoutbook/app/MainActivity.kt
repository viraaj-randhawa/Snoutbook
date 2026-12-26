package com.snoutbook.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
        // The strip behind the three navigation buttons. Android 10 to 14 can
        // only make it white or black, so the app draws its own
        // (system_bars.dart). Android 15 takes the window's colour, and without
        // its strip the buttons don't change with light and dark.
        if (Build.VERSION.SDK_INT in Build.VERSION_CODES.Q..34) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    /** The phone went light or dark: the activity stays, so its colour is set again. */
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        window.setBackgroundDrawableResource(R.color.paper)
    }

    /**
     * The two channels the service sends to (round 7): "nearby" for a dog added
     * or seen near you, "dogs" for your own dog scanned. Each can be silenced
     * on its own in the phone's settings. Creating an existing channel is a
     * no-op, so this runs on every start.
     */
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel(
                "nearby",
                "Dogs near you",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply { description = "A dog added or seen near you" },
        )
        manager.createNotificationChannel(
            NotificationChannel(
                "dogs",
                "Your dogs",
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply { description = "Someone spotted your dog" },
        )
    }
}
