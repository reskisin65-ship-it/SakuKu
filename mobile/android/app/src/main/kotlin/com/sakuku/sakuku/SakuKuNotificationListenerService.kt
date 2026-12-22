package com.sakuku.sakuku

import android.app.Notification
import android.content.Intent
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class SakuKuNotificationListenerService : NotificationListenerService() {
    override fun onNotificationPosted(notification: StatusBarNotification?) {
        if (notification == null) {
            return
        }
        val enabledPackages = getSharedPreferences(
            "sakuku_notification_listener",
            MODE_PRIVATE
        ).getStringSet("enabled_packages", emptySet()) ?: emptySet()
        if (!enabledPackages.contains(notification.packageName)) {
            return
        }

        val extras = notification.notification.extras
        val intent = Intent(MainActivity.ACTION_NOTIFICATION_POSTED)
            .setPackage(packageName)
            .putExtra("packageName", notification.packageName)
            .putExtra("postTime", notification.postTime)
            .putExtra(
                "title",
                extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            )
            .putExtra(
                "text",
                extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            )
            .putExtra(
                "subText",
                extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()
            )
            .putExtra(
                "bigText",
                extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            )
        sendBroadcast(intent)
    }
}
