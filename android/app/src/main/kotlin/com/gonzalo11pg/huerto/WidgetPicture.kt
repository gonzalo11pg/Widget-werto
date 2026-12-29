package com.gonzalo11pg.huerto

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min

/**
 * Puts together the landscape and the garden for a widget of any size, always
 * enlarging the art by whole numbers. Both come from lib/widget/widget_images.dart.
 */
class WidgetPicture(
    private val scene: Bitmap,
    private val garden: Bitmap,
    private val hasGreenhouse: Boolean,
) {
    /** [cornerRadius] is for the versions of Android that do not round widgets. */
    fun draw(width: Int, height: Int, hasRoomForGarden: Boolean, cornerRadius: Float): Bitmap {
        val picture = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(picture)
        if (cornerRadius > 0) {
            val shape = Path().apply {
                addRoundRect(
                    0f, 0f, width.toFloat(), height.toFloat(),
                    cornerRadius, cornerRadius, Path.Direction.CW,
                )
            }
            canvas.clipPath(shape)
        }
        if (hasRoomForGarden) {
            val beds = Beds.fitting(garden.width / PLOT_WIDTH, width, height)
            val top = height - beds.height - 2 * beds.scale
            // The plots stand where the field starts.
            drawScene(canvas, width, height, fieldTop = top + SOIL_TOP * beds.scale)
            drawGarden(canvas, beds, width, top)
        } else {
            // Only the tops of the hills, below the text.
            drawScene(canvas, width, height, fieldTop = height)
        }
        return picture
    }

    private fun drawScene(canvas: Canvas, width: Int, height: Int, fieldTop: Int) {
        val scale = ceil(width / scene.width.toFloat()).toInt()
        val left = (width - scene.width * scale) / 2
        val top = fieldTop - FIELD_TOP * scale
        // The sky and the field go on beyond the picture.
        canvas.drawColor(scene.getPixel(0, 0))
        val bottom = top + scene.height * scale
        val field = Paint().apply { color = scene.getPixel(0, scene.height - 1) }
        canvas.drawRect(0f, bottom.toFloat(), width.toFloat(), height.toFloat(), field)
        canvas.drawBitmap(
            scene, null, Rect(left, top, left + scene.width * scale, bottom), SHARP,
        )
    }

    private fun drawGarden(canvas: Canvas, beds: Beds, width: Int, top: Int) {
        val cellWidth = PLOT_WIDTH * beds.scale
        val cellHeight = PLOT_HEIGHT * beds.scale
        if (hasGreenhouse) drawGreenhouse(canvas, beds, width, top)
        for (i in 0 until beds.plots) {
            val row = i / beds.columns
            val inRow = min(beds.columns, beds.plots - row * beds.columns)
            val x = (width - inRow * cellWidth) / 2 + i % beds.columns * cellWidth
            val y = top + row * cellHeight
            canvas.drawBitmap(
                garden,
                Rect(i * PLOT_WIDTH, 0, (i + 1) * PLOT_WIDTH, PLOT_HEIGHT),
                Rect(x, y, x + cellWidth, y + cellHeight),
                SHARP,
            )
        }
    }

    private fun drawGreenhouse(canvas: Canvas, beds: Beds, width: Int, top: Int) {
        val glassWidth = (beds.columns * PLOT_WIDTH + 2) * beds.scale
        val left = ((width - glassWidth) / 2).toFloat()
        val right = left + glassWidth
        val bottom = (top + beds.height).toFloat()
        val line = beds.scale.toFloat()
        val glass = Paint().apply { color = Color.argb(0x60, 0xE8, 0xF6, 0xFA) }
        val frame = Paint().apply { color = Color.argb(0xD0, 0xFF, 0xFF, 0xFF) }
        canvas.drawRect(left, top.toFloat(), right, bottom, glass)
        canvas.drawRect(left, top.toFloat(), right, top + line, frame)
        for (i in 0..beds.columns) {
            val x = left + i * PLOT_WIDTH * line + if (i == beds.columns) line else 0f
            canvas.drawRect(x, top.toFloat(), x + line, bottom, frame)
        }
    }

    /** The plots in rows, as large as they fit. */
    private class Beds(val plots: Int, rows: Int, val scale: Int) {
        val columns = ceil(plots / rows.toFloat()).toInt()
        val height = rows * PLOT_HEIGHT * scale

        companion object {
            fun fitting(plots: Int, width: Int, height: Int): Beds =
                (1..3).map { rows ->
                    val columns = ceil(plots / rows.toFloat()).toInt()
                    val widest = width * 0.95f / (columns * PLOT_WIDTH + 2)
                    val tallest = height * GARDEN_SHARE / (rows * PLOT_HEIGHT)
                    Beds(plots, rows, max(1, min(widest, tallest).toInt()))
                }.maxBy { it.scale } // The first one, with fewer rows, if equal.
        }
    }

    companion object {
        /** Part of the height for the garden; the rest is for the weather. */
        const val GARDEN_SHARE = 0.38f

        // As in lib/widget/widget_images.dart and lib/sprites.dart.
        private const val PLOT_WIDTH = 18
        private const val PLOT_HEIGHT = 26
        private const val SOIL_TOP = 10
        private const val FIELD_TOP = 136

        private val SHARP = Paint().apply { isFilterBitmap = false }
    }
}
