package com.habitbotany.app

import android.Manifest
import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import java.time.LocalDate
import java.time.LocalTime

class GardenReminderWorker(context: Context, parameters: WorkerParameters) : CoroutineWorker(context, parameters) {
    override suspend fun doWork(): Result {
        val app = applicationContext as BotanyApplication
        val today=LocalDate.now()
        val now=LocalTime.now().hour*60+LocalTime.now().minute
        val prefs=app.getSharedPreferences("reminder_delivery",0)
        val manager=app.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(NotificationChannel("garden_care","Garden reminders",NotificationManager.IMPORTANCE_DEFAULT).apply { description="A gentle nudge for the habits you choose." })
        val allowed=Build.VERSION.SDK_INT<33 || ContextCompat.checkSelfPermission(app,Manifest.permission.POST_NOTIFICATIONS)==PackageManager.PERMISSION_GRANTED
        app.repository.all().filter { it.archivedDay==null && it.reminders && it.scheduled(today) && !it.watered(today) && now>=it.reminderMinute }.forEach { habit ->
            if(allowed && prefs.getLong(habit.id,Long.MIN_VALUE)!=today.toEpochDay()) {
                val pending=PendingIntent.getActivity(app,habit.id.hashCode(),Intent(app,MainActivity::class.java).putExtra("habit_id",habit.id),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                val notification=NotificationCompat.Builder(app,"garden_care").setSmallIcon(R.drawable.ic_notification)
                    .setContentTitle("Your ${habit.species.title.lowercase()} is ready for a little care")
                    .setContentText("${habit.name} · A little water, a little growth. 💧")
                    .setContentIntent(pending).setAutoCancel(true).build()
                manager.notify(habit.id.hashCode(),notification)
                prefs.edit().putLong(habit.id,today.toEpochDay()).apply()
            }
        }
        GardenWidget.updateAll(app)
        return Result.success()
    }
}
