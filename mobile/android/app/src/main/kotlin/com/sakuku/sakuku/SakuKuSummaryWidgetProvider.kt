package com.sakuku.sakuku

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class SakuKuSummaryWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "sakuku_home_widget"
        const val EXTRA_QUICK_ACTION = "sakuku_quick_action"

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val componentName = ComponentName(context, SakuKuSummaryWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(componentName)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val balanceText = prefs.getString("balance_text", "Rp0") ?: "Rp0"
            val summaryText = prefs.getString("summary_text", "Masuk: Rp0  •  Keluar: Rp0")
                ?: "Masuk: Rp0  •  Keluar: Rp0"
            val periodText = prefs.getString("period_text", "Bulan Ini") ?: "Bulan Ini"

            val views = RemoteViews(context.packageName, R.layout.sakuku_summary_widget)
            views.setTextViewText(R.id.widget_balance, balanceText)
            views.setTextViewText(R.id.widget_summary_line, summaryText)
            views.setTextViewText(R.id.widget_period, periodText)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                createLaunchIntent(context, null, 100)
            )
            views.setOnClickPendingIntent(
                R.id.btn_widget_expense,
                createLaunchIntent(context, "pengeluaran", 101)
            )
            views.setOnClickPendingIntent(
                R.id.btn_widget_income,
                createLaunchIntent(context, "pendapatan", 102)
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        private fun createLaunchIntent(
            context: Context,
            quickAction: String?,
            requestCode: Int
        ): PendingIntent {
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                if (quickAction != null) {
                    putExtra(EXTRA_QUICK_ACTION, quickAction)
                }
            }
            return PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
