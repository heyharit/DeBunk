package com.themadbrogrammers.bunkmate

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class DeBunkWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                val title = widgetData.getString("widget_title", "DeBunk")
                val subtitle = widgetData.getString("widget_subtitle", "Open app to sync")
                val state = widgetData.getString("widget_state", "warning")
                
                setTextViewText(R.id.widget_title, title)
                setTextViewText(R.id.widget_subtitle, subtitle)
                
                when (state) {
                    "safe" -> {
                        setInt(R.id.widget_container, "setBackgroundResource", R.drawable.widget_bg_safe)
                        setImageViewResource(R.id.widget_status_icon, android.R.drawable.presence_online)
                    }
                    "danger" -> {
                        setInt(R.id.widget_container, "setBackgroundResource", R.drawable.widget_bg_danger)
                        setImageViewResource(R.id.widget_status_icon, android.R.drawable.presence_busy)
                    }
                    else -> {
                        // warning / default
                        setInt(R.id.widget_container, "setBackgroundResource", R.drawable.widget_bg_warning)
                        setImageViewResource(R.id.widget_status_icon, android.R.drawable.presence_away)
                    }
                }
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
