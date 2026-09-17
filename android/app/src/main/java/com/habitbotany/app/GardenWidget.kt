package com.habitbotany.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.os.Bundle
import android.graphics.Bitmap
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import kotlinx.coroutines.launch
import java.time.LocalDate

class GardenWidget : AppWidgetProvider() {
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) { onUpdate(context,manager,intArrayOf(id)) }
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val result = goAsync()
        (context.applicationContext as BotanyApplication).appScope.launch {
            try { updateAll(context) } finally { result.finish() }
        }
    }
    companion object {
        suspend fun updateAll(context: Context) {
            val manager=AppWidgetManager.getInstance(context)
            val ids=manager.getAppWidgetIds(ComponentName(context,GardenWidget::class.java))
            if(ids.isEmpty()) return
            val app=context.applicationContext as BotanyApplication
            val habits=app.repository.all().filter { it.archivedDay==null }
            val today=LocalDate.now()
            val due=habits.filter { it.scheduled(today) }
            val featuredId=app.getSharedPreferences("garden_preferences",0).getString("widget_habit",null)
            val featured=habits.firstOrNull { it.id==featuredId } ?: habits.firstOrNull()
            ids.forEach { id ->
                val small=manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH)<240
                val bitmap=if(small && featured!=null) Bitmap.createBitmap(500,500,Bitmap.Config.ARGB_8888).also { image ->
                    CanvasDrawScope().draw(Density(1f),LayoutDirection.Ltr,Canvas(image.asImageBitmap()),Size(500f,500f)) {
                        drawRect(Parchment)
                        translate(250f,440f) { scale(1.35f,1.35f,Offset.Zero) { drawPlant(featured.species,GrowthEngine.calculate(featured,today).stage.toFloat(),variety=featured.variety) } }
                    }
                } else GardenSharing.bitmap(habits,today,GardenLight.now(),false,500)
                val views=RemoteViews(context.packageName,R.layout.garden_widget).apply {
                    setImageViewBitmap(R.id.widget_garden,bitmap)
                    setTextViewText(R.id.widget_caption,if(small&&featured!=null) "${featured.name} · ${GrowthEngine.calculate(featured,today).streak} days" else "${due.count { it.watered(today) }} of ${due.size} habits watered")
                    setOnClickPendingIntent(R.id.widget_root,PendingIntent.getActivity(context,id,Intent(context,MainActivity::class.java).putExtra("habit_id",if(small) featured?.id else null),PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
                }
                manager.updateAppWidget(id,views)
            }
        }
    }
}
