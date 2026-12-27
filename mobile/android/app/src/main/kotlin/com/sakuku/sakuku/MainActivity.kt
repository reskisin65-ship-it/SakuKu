package com.sakuku.sakuku

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.pm.ApplicationInfo
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.content.pm.PackageManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.Canvas
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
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

    private var shortcutChannel: MethodChannel? = null
    private var pendingQuickAction: String? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        pendingQuickAction = intent?.getStringExtra(SakuKuSummaryWidgetProvider.EXTRA_QUICK_ACTION)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = intent.getStringExtra(SakuKuSummaryWidgetProvider.EXTRA_QUICK_ACTION)
        if (!action.isNullOrBlank()) {
            pendingQuickAction = action
            shortcutChannel?.invokeMethod("onQuickAction", action)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sakuku/shortcuts_widget"
        )
        shortcutChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeInitialQuickAction" -> {
                    val action = pendingQuickAction
                    pendingQuickAction = null
                    result.success(action)
                }
                "updateWidgetSummary" -> {
                    val balanceText = call.argument<String>("balanceText") ?: "Rp0"
                    val summaryText = call.argument<String>("summaryText") ?: "Masuk: Rp0  •  Keluar: Rp0"
                    val periodText = call.argument<String>("periodText") ?: "Bulan Ini"
                    getSharedPreferences(SakuKuSummaryWidgetProvider.PREFS_NAME, MODE_PRIVATE)
                        .edit()
                        .putString("balance_text", balanceText)
                        .putString("summary_text", summaryText)
                        .putString("period_text", periodText)
                        .apply()
                    SakuKuSummaryWidgetProvider.updateAllWidgets(this)
                    result.success(true)
                }
                "requestPinWidget" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val manager = AppWidgetManager.getInstance(this)
                        val provider = ComponentName(this, SakuKuSummaryWidgetProvider::class.java)
                        if (manager.isRequestPinAppWidgetSupported) {
                            manager.requestPinAppWidget(provider, null, null)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    } else {
                        result.success(false)
                    }
                }
                "refreshDynamicShortcuts" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N_MR1) {
                        val shortcutManager = getSystemService(ShortcutManager::class.java)
                        val expenseShortcut = ShortcutInfo.Builder(this, "dynamic_add_expense")
                            .setShortLabel("Pengeluaran")
                            .setLongLabel("Catat Pengeluaran")
                            .setIcon(Icon.createWithResource(this, android.R.drawable.ic_input_add))
                            .setIntent(
                                Intent(this, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    putExtra(SakuKuSummaryWidgetProvider.EXTRA_QUICK_ACTION, "pengeluaran")
                                }
                            )
                            .build()
                        val incomeShortcut = ShortcutInfo.Builder(this, "dynamic_add_income")
                            .setShortLabel("Pendapatan")
                            .setLongLabel("Catat Pendapatan")
                            .setIcon(Icon.createWithResource(this, android.R.drawable.ic_input_add))
                            .setIntent(
                                Intent(this, MainActivity::class.java).apply {
                                    action = Intent.ACTION_VIEW
                                    putExtra(SakuKuSummaryWidgetProvider.EXTRA_QUICK_ACTION, "pendapatan")
                                }
                            )
                            .build()
                        shortcutManager?.dynamicShortcuts = listOf(expenseShortcut, incomeShortcut)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "sakuku/files"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveToDownloads" -> {
                    val fileName = call.argument<String>("fileName")
                    val mimeType = call.argument<String>("mimeType")
                    val bytes = call.argument<ByteArray>("bytes")
                    if (fileName == null || mimeType == null || bytes == null) {
                        result.error("invalid_args", "Data file tidak lengkap.", null)
                    } else {
                        try {
                            result.success(saveToDownloads(fileName, mimeType, bytes)?.toString())
                        } catch (error: Exception) {
                            result.error("save_failed", error.message, null)
                        }
                    }
                }
                "shareFile" -> {
                    val uri = call.argument<String>("uri")
                    val mimeType = call.argument<String>("mimeType")
                    if (uri == null || mimeType == null) {
                        result.error("invalid_args", "Data file tidak lengkap.", null)
                    } else {
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = mimeType
                            putExtra(Intent.EXTRA_STREAM, Uri.parse(uri))
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(Intent.createChooser(intent, "Bagikan laporan"))
                        result.success(true)
                    }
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

    private fun saveToDownloads(fileName: String, mimeType: String, bytes: ByteArray): Uri? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
                ?: throw IllegalStateException("Penyimpanan tidak tersedia.")
            val file = java.io.File(dir, fileName)
            file.writeBytes(bytes)
            return Uri.fromFile(file)
        }
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
            put(MediaStore.Downloads.MIME_TYPE, mimeType)
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            put(MediaStore.Downloads.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IllegalStateException("Gagal membuat file di folder Download.")
        contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
            ?: throw IllegalStateException("Gagal menulis file laporan.")
        values.clear()
        values.put(MediaStore.Downloads.IS_PENDING, 0)
        contentResolver.update(uri, values, null, null)
        return uri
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
