package com.salman.khoroch

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/// Khoroch launcher widget: left-to-spend + today's spend.
/// Reads the summary the Flutter app writes into
/// FlutterSharedPreferences (keys flutter.widget_*).
/// Tap opens the app; the + button opens it for quick add.
class KhorochWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.khoroch_widget)
            val prefs = context.getSharedPreferences(
                "FlutterSharedPreferences", Context.MODE_PRIVATE
            )
            val left = prefs.getString("flutter.widget_left", null)
            val today = prefs.getString("flutter.widget_today", null)
            val label = prefs.getString("flutter.widget_label", null)
            views.setTextViewText(
                R.id.widget_label, label ?: "LEFT TO SPEND"
            )
            views.setTextViewText(R.id.widget_left, left ?: "Open Khoroch")
            views.setTextViewText(
                R.id.widget_today,
                if (today != null) "Today $today" else "Tap to open"
            )
            val launch = context.packageManager
                .getLaunchIntentForPackage(context.packageName)
            if (launch != null) {
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
                views.setOnClickPendingIntent(
                    R.id.widget_root,
                    PendingIntent.getActivity(context, 0, launch, flags)
                )
                val add = Intent(launch).putExtra("khoroch_quick_add", true)
                views.setOnClickPendingIntent(
                    R.id.widget_add,
                    PendingIntent.getActivity(context, 1, add, flags)
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
