package com.gonzalo11pg.huerto

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.text.format.DateFormat
import android.text.format.DateUtils
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Date
import kotlin.math.max
import kotlin.math.roundToInt
import org.json.JSONObject

/** Shows the weather, over the garden, with what the app leaves in lib/widget/. */
class GardenWidget : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val summary = widgetData.getString("summary_v2", null)?.let { JSONObject(it) }
        val picture = WidgetPicture(
            scene = summary.image("scene_image") ?: context.art(R.drawable.widget_scene),
            garden = summary.image("garden_image") ?: context.art(R.drawable.widget_garden),
            hasGreenhouse = summary?.getBoolean("has_greenhouse") ?: false,
        )
        for (id in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(id)
            appWidgetManager.updateAppWidget(
                id,
                forEachSize(context, options) { width, height ->
                    WidgetViews(context, picture, summary, width, height).build()
                },
            )
        }
    }

    /** The widget has been resized. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) = onUpdate(context, appWidgetManager, intArrayOf(appWidgetId))

    /** One layout for each size, in dp, that the home screen may ask for. */
    private fun forEachSize(
        context: Context,
        options: Bundle,
        build: (Int, Int) -> RemoteViews,
    ): RemoteViews {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            @Suppress("DEPRECATION")
            val sizes = options.getParcelableArrayList<SizeF>(
                AppWidgetManager.OPTION_APPWIDGET_SIZES,
            )
            if (!sizes.isNullOrEmpty()) {
                return RemoteViews(
                    sizes.distinct().associateWith {
                        build(it.width.roundToInt(), it.height.roundToInt())
                    },
                )
            }
        }
        fun size(name: String, default: Int) = options.getInt(name).takeIf { it > 0 } ?: default
        val portrait = build(
            size(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 320),
            size(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 160),
        )
        val landscape = build(
            size(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 320),
            size(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 160),
        )
        return RemoteViews(landscape, portrait)
    }

    private fun JSONObject?.image(key: String): Bitmap? =
        this?.let { BitmapFactory.decodeFile(it.getString(key)) }

    private fun Context.art(id: Int): Bitmap =
        BitmapFactory.decodeResource(resources, id, BitmapFactory.Options().apply { inScaled = false })
}

/** The contents of a widget of [width] × [height] dp. */
private class WidgetViews(
    private val context: Context,
    private val picture: WidgetPicture,
    private val summary: JSONObject?,
    private val width: Int,
    private val height: Int,
) {
    private val isRow = height < 100
    private val textColor =
        if (summary?.getBoolean("is_day") != false) Color.rgb(0x4A, 0x2F, 0x27)
        else Color.rgb(0xFF, 0xF3, 0xD9)

    private val views = RemoteViews(
        context.packageName,
        if (isRow) R.layout.garden_widget_row else R.layout.garden_widget,
    )

    fun build(): RemoteViews {
        views.setOnClickPendingIntent(
            android.R.id.background,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
        )
        views.setImageViewBitmap(
            R.id.picture,
            picture.draw(
                pixels(width),
                pixels(height),
                hasRoomForGarden = !isRow,
                cornerRadius = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) pixels(16).toFloat() else 0f,
            ),
        )
        // With no game yet, the layout already invites to start one.
        summary?.let(::showWeather)
        return views
    }

    private fun showWeather(summary: JSONObject) {
        views.setVisible(R.id.empty, false)
        views.setVisible(R.id.weather, true)
        // The launcher may apply this over what it already shows, so everything
        // that was added before has to go.
        for (id in CONTAINERS) views.removeAllViews(id)
        val city = summary.getString("city")
        if (summary.isNull("temperature")) {
            views.setVisible(R.id.place, true)
            views.text(R.id.place, city)
            views.text(R.id.temperature, "")
            views.setVisible(R.id.condition, false)
            views.setVisible(R.id.icon_large, false)
            views.setVisible(R.id.icon_medium, false)
            views.setVisible(R.id.icon_small, false)
            showCounts(summary, if (isRow || width >= WIDE) R.id.counts_side else R.id.counts_below)
            return
        }

        val isWide = width >= WIDE
        val hasCounts = hasCounts(summary)
        // Height for the weather, without the line of the city.
        val room = (height * (1 - WidgetPicture.GARDEN_SHARE)).toInt() - 10 - 18
        val counts = when {
            !hasCounts -> null
            isRow -> R.id.counts_side.takeIf { isWide }
            isWide -> if (height < 165) R.id.counts_beside else R.id.counts_side
            room >= 24 + 40 -> R.id.counts_below
            else -> R.id.counts_beside.takeIf { width >= 200 }
        }
        // In a narrow widget the notices leave less for the temperature.
        val besideNotices = !isWide && counts == R.id.counts_beside
        val widest = (width - 28 - (if (besideNotices) 110 else 0)) * 2 / 5
        val left = room - (if (counts == R.id.counts_below) 24 else 0)
        // The temperature comes first: the hours only go below if it stays large.
        val hoursBelow = !isRow && left >= 72 + 20 + (if (isWide) 56 else 40)
        val hasCondition = isRow || left >= 20 + 32
        val size =
            if (isRow) (if (hasCounts) 38 else 44)
            else (left - (if (hoursBelow) 72 else 0) - (if (hasCondition) 20 else 0))
                .coerceAtMost(widest).coerceIn(28, 76)

        val time = formatTime(summary.getLong("updated_at"))
        // A row has little width: the icon already tells the rest.
        val isShort = isRow && width < 360
        views.setVisible(R.id.place, !isRow || width >= 170)
        views.text(
            R.id.place,
            if (isShort) city else context.getString(R.string.widget_place, city, time),
        )
        val temperature = degrees(summary.getInt("temperature"))
        views.text(R.id.temperature, temperature)
        views.setTextViewTextSize(R.id.temperature, TypedValue.COMPLEX_UNIT_DIP, size.toFloat())
        val isDay = summary.getBoolean("is_day")
        val condition = summary.getString("condition")
        val shown = when {
            size >= 62 -> R.id.icon_large
            size >= 40 -> R.id.icon_medium
            else -> R.id.icon_small
        }
        for (id in intArrayOf(R.id.icon_large, R.id.icon_medium, R.id.icon_small)) {
            views.setVisible(id, id == shown)
        }
        views.setImageViewResource(shown, iconOf(condition, isDay))
        views.setVisible(R.id.condition, hasCondition && (!isRow || width >= 170))
        showCondition(summary, nameOf(condition, isDay), isShort)

        // What the rest takes, about.
        val icon = if (size >= 62) 72 else if (size >= 40) 54 else 42
        val used = 36 + icon + size * temperature.length * 42 / 100 + when {
            isRow -> 106 + (if (hasCounts) 100 else 0)
            counts == R.id.counts_beside -> 112
            else -> 0
        }
        val hours = summary.nextHours()
        if (hoursBelow) {
            showHours(R.id.hours_below, hours, ((width - 28) / 48).coerceAtMost(8))
        } else {
            showHours(R.id.hours_side, hours, ((width - used) / 44).coerceIn(0, 6))
        }
        counts?.let { showCounts(summary, it) }
    }

    private fun showCondition(summary: JSONObject, name: String, isShort: Boolean) {
        if (summary.isNull("max")) {
            views.text(R.id.condition, name)
            return
        }
        val max = summary.getInt("max")
        val min = summary.getInt("min")
        val range = context.getString(R.string.widget_range, max, min)
        views.text(
            R.id.condition,
            if (isShort) range else context.getString(R.string.widget_condition, name, range),
        )
        views.setContentDescription(
            R.id.condition,
            context.getString(R.string.widget_range_spoken, name, max, min),
        )
    }

    private fun showHours(container: Int, hours: List<JSONObject>, count: Int) {
        for (hour in hours.take(count)) {
            val item = RemoteViews(context.packageName, R.layout.widget_hour)
            val isDay = hour.getBoolean("is_day")
            val condition = hour.getString("condition")
            item.text(R.id.hour, formatHour(hour.getLong("time")))
            item.text(R.id.hour_temperature, degrees(hour.getInt("temperature")))
            item.setImageViewResource(R.id.hour_icon, iconOf(condition, isDay))
            item.setContentDescription(R.id.hour_icon, nameOf(condition, isDay))
            views.addView(container, item)
        }
    }

    private fun hasCounts(summary: JSONObject) =
        summary.getInt("ready_count") > 0 ||
            summary.getInt("thirsty_count") > 0 ||
            summary.getBoolean("frost_warning")

    private fun showCounts(summary: JSONObject, container: Int) {
        if (!hasCounts(summary)) return
        val counts = RemoteViews(context.packageName, R.layout.widget_counts)
        counts.setVisible(R.id.frost, summary.getBoolean("frost_warning"))
        fun show(key: String, icon: Int, text: Int, description: Int) {
            val count = summary.getInt(key)
            counts.setVisible(icon, count > 0)
            counts.setVisible(text, count > 0)
            counts.setTextViewText(text, count.toString())
            counts.setContentDescription(
                text,
                context.resources.getQuantityString(description, count, count),
            )
        }
        show("ready_count", R.id.ready_icon, R.id.ready, R.plurals.widget_ready)
        show("thirsty_count", R.id.thirsty_icon, R.id.thirsty, R.plurals.widget_thirsty)
        views.addView(container, counts)
    }

    /** Every two hours, from the next one that has not started yet. */
    private fun JSONObject.nextHours(): List<JSONObject> {
        val hours = getJSONArray("next_hours")
        return (0 until hours.length())
            .map { hours.getJSONObject(it) }
            .filter { it.getLong("time") > System.currentTimeMillis() }
            .filterIndexed { i, _ -> i % 2 == 0 }
    }

    private fun iconOf(condition: String, isDay: Boolean) = when (condition) {
        "clear" -> if (isDay) R.drawable.widget_weather_clear else R.drawable.widget_weather_clear_night
        "partlyCloudy" ->
            if (isDay) R.drawable.widget_weather_partly_cloudy
            else R.drawable.widget_weather_partly_cloudy_night
        "fog" -> R.drawable.widget_weather_fog
        "rain" -> R.drawable.widget_weather_rain
        "snow" -> R.drawable.widget_weather_snow
        "storm" -> R.drawable.widget_weather_storm
        else -> R.drawable.widget_weather_cloudy
    }

    private fun nameOf(condition: String, isDay: Boolean) = context.getString(
        when (condition) {
            "clear" -> if (isDay) R.string.weather_clear else R.string.weather_clear_night
            "partlyCloudy" -> R.string.weather_partly_cloudy
            "fog" -> R.string.weather_fog
            "rain" -> R.string.weather_rain
            "snow" -> R.string.weather_snow
            "storm" -> R.string.weather_storm
            else -> R.string.weather_cloudy
        },
    )

    private fun degrees(value: Int) = context.getString(R.string.widget_degrees, value)

    /** The hour, or the day too if it is not from today. */
    private fun formatTime(millis: Long): String {
        val time = DateFormat.getTimeFormat(context).format(Date(millis))
        if (DateUtils.isToday(millis)) return time
        val day = DateUtils.formatDateTime(
            context,
            millis,
            DateUtils.FORMAT_SHOW_DATE or DateUtils.FORMAT_ABBREV_ALL or DateUtils.FORMAT_NO_YEAR,
        )
        return "$day $time"
    }

    private fun formatHour(millis: Long): String {
        val pattern = if (DateFormat.is24HourFormat(context)) "HH:mm" else "h a"
        return DateFormat.format(pattern, millis).toString()
    }

    private fun pixels(dp: Int) = max(1, (dp * context.resources.displayMetrics.density).roundToInt())

    private fun RemoteViews.text(id: Int, text: String) {
        setTextViewText(id, text)
        setTextColor(id, textColor)
    }

    private fun RemoteViews.setVisible(id: Int, isVisible: Boolean) =
        setViewVisibility(id, if (isVisible) View.VISIBLE else View.GONE)

    private companion object {
        /** From this width, in dp, there is room at the right of the temperature. */
        const val WIDE = 230

        /** Where views are added. A layout may not have them all. */
        val CONTAINERS = intArrayOf(
            R.id.hours_side,
            R.id.hours_below,
            R.id.counts_side,
            R.id.counts_beside,
            R.id.counts_below,
        )
    }
}
