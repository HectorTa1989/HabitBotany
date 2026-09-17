package com.habitbotany.app

import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.inset
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.core.content.FileProvider
import java.io.File
import java.time.LocalDate

object GardenSharing {
    fun bitmap(habits: List<Habit>, today: LocalDate, light: GardenLight, watermark: Boolean, width: Int = 1080, theme: String = "Natural"): Bitmap {
        val bitmap = Bitmap.createBitmap(width, width, Bitmap.Config.ARGB_8888)
        CanvasDrawScope().draw(Density(1f), LayoutDirection.Ltr, Canvas(bitmap.asImageBitmap()), Size(width.toFloat(), width.toFloat())) {
            drawRect(if(light == GardenLight.NIGHT) light.sky else Parchment)
            if(habits.size<=6) drawGarden(habits, today, light, theme = theme)
            else {
                val gardens=habits.chunked(6)
                val columns=kotlin.math.ceil(kotlin.math.sqrt(gardens.size.toDouble())).toInt()
                val tile=size.width/columns
                gardens.forEachIndexed { i, group ->
                    inset(left=(i%columns)*tile,top=(i/columns)*tile,right=size.width-(i%columns+1)*tile,bottom=size.height-(i/columns+1)*tile) {
                        drawGarden(group,today,light,theme=theme)
                    }
                }
            }
        }
        if(watermark) android.graphics.Canvas(bitmap).drawText("HabitBotany", width*.06f, width*.96f, Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if(light == GardenLight.NIGHT) 0xFFE7ECD9.toInt() else 0xFF49664B.toInt()
            textSize = width*.029f; typeface = Typeface.create("serif", Typeface.NORMAL)
        })
        return bitmap
    }
    fun share(context: Context, habits: List<Habit>, today: LocalDate, light: GardenLight, pro: Boolean, theme: String = "Natural", celebration: Pair<String,Int>? = null) {
        val folder = File(context.cacheDir, "cards").apply { mkdirs() }
        val file = File(folder, "my-garden.png")
        val bitmap = bitmap(habits, today, light, !pro, theme = theme)
        if(celebration != null) android.graphics.Canvas(bitmap).apply {
            drawText("${celebration.second} days of showing up", 540f, 80f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFF49664B.toInt(); textSize=40f; textAlign=Paint.Align.CENTER; typeface=Typeface.create("serif",Typeface.NORMAL) })
        }
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        bitmap.recycle()
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
        val best = habits.maxByOrNull { GrowthEngine.calculate(it, today).streak }
        val caption = celebration?.let { "Day ${it.second} of ${it.first} 🌸 #HabitBotany" }
            ?: best?.let { "Day ${GrowthEngine.calculate(it, today).streak} of ${it.name} 🌸 #HabitBotany" } ?: "A little care, a little growth. 🌱 #HabitBotany"
        val send = Intent(Intent.ACTION_SEND).apply {
            type="image/png"; putExtra(Intent.EXTRA_STREAM, uri); putExtra(Intent.EXTRA_TEXT, caption)
            clipData=android.content.ClipData.newUri(context.contentResolver, "My garden", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(send, "Share your garden"))
    }
}
