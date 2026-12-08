package com.expencetrack.expense_track

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class SpendarQuickWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val todaySpend = widgetData.getString("today_spend", null) ?: "Tap to log"
            val subtitle = widgetData.getString("safe_today", null) ?: "Quick offline tracker"

            val views = RemoteViews(context.packageName, R.layout.spendar_quick_widget).apply {
                setTextViewText(R.id.widget_today_spend, todaySpend)
                setTextViewText(R.id.widget_subtitle, subtitle)

                val openAppIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                )
                setOnClickPendingIntent(R.id.widget_root, openAppIntent)

                val quickAddIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("spendar://quickadd?mode=expense"),
                )
                setOnClickPendingIntent(R.id.widget_add_btn, quickAddIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
