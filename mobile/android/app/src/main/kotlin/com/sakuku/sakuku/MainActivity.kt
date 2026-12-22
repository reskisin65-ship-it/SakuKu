package com.sakuku.sakuku

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        const val ACTION_NOTIFICATION_POSTED =
            "com.sakuku.sakuku.NOTIFICATION_POSTED"
    }

    private var eventSink: EventChannel.EventSink? = null
    private val notificationReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action != ACTION_NOTIFICATION_POSTED) {
                return
            }
            eventSink?.success(
                mapOf(
                    "packageName" to intent.getStringExtra("packageName"),
                    "postTime" to intent.getLongExtra("postTime", 0L),
                    "title" to intent.getStringExtra("title"),
                    "text" to intent.getStringExtra("text"),
                    "subText" to intent.getStringExtra("subText"),
                    "bigText" to intent.getStringExtra("bigText")
                )
            )
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sakuku/notification_listener"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isPermissionGranted" -> result.success(isNotificationListenerGranted())
                "openSettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(true)
                }
                "setEnabledPackages" -> {
                    val packages = (call.arguments as? List<*>)
                        ?.mapNotNull { it as? String }
                        ?.toSet()
                        ?: emptySet()
                    getSharedPreferences("sakuku_notification_listener", MODE_PRIVATE)
                        .edit()
                        .putStringSet("enabled_packages", packages)
                        .apply()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sakuku/notification_listener_events"
        ).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) {
                    eventSink = sink
                    val filter = IntentFilter(ACTION_NOTIFICATION_POSTED)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        registerReceiver(
                            notificationReceiver,
                            filter,
                            Context.RECEIVER_NOT_EXPORTED
                        )
                    } else {
                        registerReceiver(notificationReceiver, filter)
                    }
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                    unregisterReceiver(notificationReceiver)
                }
            }
        )
    }

    private fun isNotificationListenerGranted(): Boolean {
        val enabledListeners = Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners"
        ) ?: return false
        val componentName = ComponentName(
            this,
            SakuKuNotificationListenerService::class.java
        )
        return enabledListeners.split(':').any {
            ComponentName.unflattenFromString(it) == componentName
        }
    }
}
