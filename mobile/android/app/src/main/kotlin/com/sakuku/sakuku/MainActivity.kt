package com.sakuku.sakuku

import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.provider.Settings
import java.io.ByteArrayOutputStream
import java.util.Locale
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
                    "sourceLabel" to intent.getStringExtra("sourceLabel"),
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
                "getInstalledApps" -> {
                    val requestedPackages = (call.arguments as? List<*>)
                        ?.mapNotNull { it as? String }
                        ?.toSet()
                    val apps = installedApplications()
                        .asSequence()
                        .filter {
                            it.packageName != packageName &&
                                (requestedPackages == null ||
                                    it.packageName in requestedPackages)
                        }
                        .map { app ->
                            mapOf(
                                "packageName" to app.packageName,
                                "label" to app.loadLabel(packageManager).toString(),
                                "icon" to appIconBytes(app)
                            )
                        }
                        .sortedBy { (it["label"] as String).lowercase(Locale.ROOT) }
                        .toList()
                    result.success(apps)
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

    @Suppress("DEPRECATION")
    private fun installedApplications(): List<ApplicationInfo> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getInstalledApplications(
                PackageManager.ApplicationInfoFlags.of(0L)
            )
        } else {
            packageManager.getInstalledApplications(0)
        }
    }

    private fun appIconBytes(app: ApplicationInfo): ByteArray {
        val size = 72
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val icon = app.loadIcon(packageManager)
        icon.setBounds(0, 0, size, size)
        icon.draw(canvas)
        val output = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
        bitmap.recycle()
        return output.toByteArray()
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
