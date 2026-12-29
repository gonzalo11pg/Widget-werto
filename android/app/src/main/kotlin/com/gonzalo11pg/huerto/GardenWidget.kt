package com.gonzalo11pg.huerto

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.text.format.DateFormat
import android.text.format.DateUtils
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Date
import org.json.JSONObject

/** Shows the picture and the summary that the app leaves in lib/widget/. */
class GardenWidget : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val views = RemoteViews(context.packageName, R.layout.garden_widget)
        views.setOnClickPendingIntent(
            android.R.id.background,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
        )
        // With no game yet, the layout already invites to start one.
        widgetData.getString("summary", null)?.let { show(context, views, JSONObject(it)) }
        appWidgetManager.updateAppWidget(appWidgetIds, views)
    }

    private fun show(context: Context, views: RemoteViews, summary: JSONObject) {
        // Null if the file is missing: then the picture of the layout stays.
        BitmapFactory.decodeFile(summary.getString("image"))
            ?.let { views.setImageViewBitmap(R.id.garden, it) }
        views.setViewVisibility(R.id.empty, View.GONE)
        views.setViewVisibility(R.id.labels, View.VISIBLE)

        val hasWeather = !summary.isNull("temperature")
        views.setVisible(R.id.temperature, hasWeather)
        val city = summary.getString("city")
        if (hasWeather) {
            val time = formatTime(context, summary.getLong("updated_at"))
            views.setTextViewText(
                R.id.temperature,
                context.getString(R.string.widget_temperature, summary.getInt("temperature")),
            )
            views.setTextViewText(R.id.place, context.getString(R.string.widget_place, city, time))
        } else {
            views.setTextViewText(R.id.place, city)
        }

        val ready = summary.getInt("ready_count")
        val thirsty = summary.getInt("thirsty_count")
        val frost = summary.getBoolean("frost_warning")
        views.setVisible(R.id.counts, ready > 0 || thirsty > 0 || frost)
        views.setVisible(R.id.frost, frost)
        for ((count, icon, text, description) in listOf(
            Count(ready, R.id.ready_icon, R.id.ready, R.plurals.widget_ready),
            Count(thirsty, R.id.thirsty_icon, R.id.thirsty, R.plurals.widget_thirsty),
        )) {
            views.setVisible(icon, count > 0)
            views.setVisible(text, count > 0)
            views.setTextViewText(text, count.toString())
            views.setContentDescription(
                text,
                context.resources.getQuantityString(description, count, count),
            )
        }
    }

    /** The hour, or the day too if it is not from today. */
    private fun formatTime(context: Context, millis: Long): String {
        val time = DateFormat.getTimeFormat(context).format(Date(millis))
        if (DateUtils.isToday(millis)) return time
        val day = DateUtils.formatDateTime(
            context,
            millis,
            DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_ALL or DateUtils.FORMAT_NO_YEAR,
        )
        return "$day $time"
    }

    private fun RemoteViews.setVisible(id: Int, isVisible: Boolean) =
        setViewVisibility(id, if (isVisible) View.VISIBLE else View.GONE)

    private data class Count(val value: Int, val icon: Int, val text: Int, val description: Int)
}
