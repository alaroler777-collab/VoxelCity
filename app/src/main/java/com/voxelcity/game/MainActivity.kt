package com.voxelcity.game

import android.app.Activity
import android.os.Bundle
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.view.MotionEvent
import android.view.View
import kotlin.math.abs
import kotlin.math.sqrt

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.decorView.systemUiVisibility =
            View.SYSTEM_UI_FLAG_FULLSCREEN or
            View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
            View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
        setContentView(VoxelGameView(this))
    }
}

private class VoxelGameView(context: android.content.Context) : View(context) {
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val grid = Array(9) { i -> IntArray(9) { j -> 1 + ((i * 7 + j * 11 + i * j) % 4) } }
    private var cameraX = 0f
    private var downX = 0f
    private var downY = 0f
    private var moved = false
    private var destroyed = 0
    private var showHelp = true
    private val tileW = 43f
    private val tileH = 24f
    private val button = RectF()

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        canvas.drawColor(Color.rgb(17, 29, 47))

        paint.color = Color.rgb(30, 51, 72)
        canvas.drawCircle(w * .82f, h * .16f, h * .13f, paint)
        paint.color = Color.rgb(37, 66, 91)
        canvas.drawRect(0f, h * .53f, w, h, paint)

        val originY = h * .30f
        for (sum in 0..16) {
            for (i in 0..8) {
                val j = sum - i
                if (j !in 0..8) continue
                val heightBlocks = grid[i][j]
                for (z in 0 until heightBlocks) {
                    drawCube(canvas, i, j, z, originY)
                }
            }
        }

        drawHud(canvas, w, h)
    }

    private fun project(i: Int, j: Int, z: Int, originY: Float): Pair<Float, Float> {
        val x = width / 2f + cameraX + (i - j) * tileW / 2f
        val y = originY + (i + j) * tileH / 2f - z * tileH
        return Pair(x, y)
    }

    private fun drawCube(canvas: Canvas, i: Int, j: Int, z: Int, originY: Float) {
        val (cx, cy) = project(i, j, z, originY)
        val hw = tileW / 2f
        val hh = tileH / 2f
        val top = Path().apply {
            moveTo(cx, cy - hh); lineTo(cx + hw, cy)
            lineTo(cx, cy + hh); lineTo(cx - hw, cy); close()
        }
        val left = Path().apply {
            moveTo(cx - hw, cy); lineTo(cx, cy + hh)
            lineTo(cx, cy + hh + tileH); lineTo(cx - hw, cy + tileH); close()
        }
        val right = Path().apply {
            moveTo(cx + hw, cy); lineTo(cx, cy + hh)
            lineTo(cx, cy + hh + tileH); lineTo(cx + hw, cy + tileH); close()
        }
        val shade = 105 + (i * 13 + j * 7 + z * 9) % 55
        paint.color = Color.rgb(shade / 2, shade, minOf(180, shade + 35))
        canvas.drawPath(left, paint)
        paint.color = Color.rgb(shade / 2, shade - 13, minOf(160, shade + 12))
        canvas.drawPath(right, paint)
        paint.color = Color.rgb(minOf(150, shade), minOf(210, shade + 35), minOf(220, shade + 55))
        canvas.drawPath(top, paint)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 1.2f
        paint.color = Color.argb(65, 5, 15, 25)
        canvas.drawPath(top, paint)
        paint.style = Paint.Style.FILL
    }

    private fun drawHud(canvas: Canvas, w: Float, h: Float) {
        paint.color = Color.argb(220, 9, 17, 30)
        canvas.drawRoundRect(RectF(18f, 16f, 270f, 88f), 18f, 18f, paint)
        paint.color = Color.WHITE
        paint.textSize = 23f
        paint.typeface = android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD)
        canvas.drawText("VOXEL CITY", 36f, 47f, paint)
        paint.textSize = 15f
        paint.typeface = android.graphics.Typeface.DEFAULT
        paint.color = Color.rgb(255, 209, 102)
        canvas.drawText("Разрушено блоков: $destroyed", 36f, 72f, paint)

        button.set(w - 166f, 20f, w - 20f, 76f)
        paint.color = Color.rgb(255, 180, 75)
        canvas.drawRoundRect(button, 17f, 17f, paint)
        paint.color = Color.rgb(28, 34, 45)
        paint.textSize = 18f
        paint.typeface = android.graphics.Typeface.create("sans-serif", android.graphics.Typeface.BOLD)
        canvas.drawText("СБРОС", button.left + 43f, button.top + 36f, paint)

        if (showHelp) {
            paint.color = Color.argb(205, 9, 17, 30)
            canvas.drawRoundRect(RectF(w / 2f - 185f, h - 66f, w / 2f + 185f, h - 18f), 16f, 16f, paint)
            paint.color = Color.WHITE
            paint.textSize = 16f
            paint.typeface = android.graphics.Typeface.DEFAULT
            canvas.drawText("Нажми на здание, чтобы разрушить блок", w / 2f - 157f, h - 36f, paint)
        }
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        when (event.action) {
            MotionEvent.ACTION_DOWN -> {
                downX = event.x
                downY = event.y
                moved = false
                return true
            }
            MotionEvent.ACTION_MOVE -> {
                val dx = event.x - downX
                if (abs(dx) > 12f) {
                    moved = true
                    cameraX += dx
                    downX = event.x
                    invalidate()
                }
                return true
            }
            MotionEvent.ACTION_UP -> {
                if (!moved && button.contains(event.x, event.y)) {
                    for (i in 0..8) for (j in 0..8) grid[i][j] = 1 + ((i * 7 + j * 11 + i * j) % 4)
                    destroyed = 0
                    showHelp = true
                    cameraX = 0f
                    invalidate()
                    return true
                }
                if (!moved) destroyNearest(event.x, event.y)
                return true
            }
        }
        return true
    }

    private fun destroyNearest(x: Float, y: Float) {
        val originY = height * .30f
        var bestI = -1
        var bestJ = -1
        var bestDistance = Float.MAX_VALUE
        for (i in 0..8) for (j in 0..8) {
            if (grid[i][j] <= 0) continue
            val (cx, cy) = project(i, j, grid[i][j] - 1, originY)
            val dx = x - cx
            val dy = y - cy
            val d = sqrt(dx * dx + dy * dy)
            if (d < bestDistance) {
                bestDistance = d
                bestI = i
                bestJ = j
            }
        }
        if (bestDistance < 58f && bestI >= 0) {
            grid[bestI][bestJ]--
            destroyed++
            showHelp = false
            invalidate()
        }
    }
}
