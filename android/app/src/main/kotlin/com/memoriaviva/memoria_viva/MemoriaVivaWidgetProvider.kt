package com.memoriaviva.memoria_viva

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class MemoriaVivaWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(
    context: Context,
    appWidgetManager: AppWidgetManager,
    appWidgetIds: IntArray,
    widgetData: SharedPreferences,
  ) {
    appWidgetIds.forEach { widgetId ->
      val views = RemoteViews(context.packageName, R.layout.memoria_viva_widget).apply {
        setTextViewText(
          R.id.widget_title,
          widgetData.getString("title", "Memoria Viva") ?: "Memoria Viva",
        )
        setTextViewText(
          R.id.widget_message,
          widgetData.getString("message", "Abre la app para ver Hoy")
            ?: "Abre la app para ver Hoy",
        )
        setTextViewText(
          R.id.widget_help,
          widgetData.getString("help", "Configura el botón de ayuda")
            ?: "Configura el botón de ayuda",
        )

        val pendingIntent = HomeWidgetLaunchIntent.getActivity(
          context,
          MainActivity::class.java,
        )
        setOnClickPendingIntent(R.id.widget_root, pendingIntent)
      }
      appWidgetManager.updateAppWidget(widgetId, views)
    }
  }
}
