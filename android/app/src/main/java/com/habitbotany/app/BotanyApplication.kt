package com.habitbotany.app

import android.app.Application
import android.content.Intent
import androidx.room.Room
import androidx.work.*
import com.onesignal.OneSignal
import com.onesignal.notifications.INotificationClickEvent
import com.onesignal.notifications.INotificationClickListener
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.Dispatchers
import java.util.concurrent.TimeUnit

class BotanyApplication : Application() {
    val appScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    val database by lazy { Room.databaseBuilder(this, GardenDatabase::class.java, "habitbotany.db").build() }
    val repository by lazy { GardenRepository(database.garden()) }
    val store by lazy { GardenStore(this) }
    override fun onCreate() {
        super.onCreate()
        store.configure()
        if(BuildConfig.ONESIGNAL_APP_ID.isNotBlank()) {
            OneSignal.initWithContext(this, BuildConfig.ONESIGNAL_APP_ID)
            OneSignal.Notifications.addClickListener(object : INotificationClickListener {
                override fun onClick(event: INotificationClickEvent) {
                    val habitId = event.notification.additionalData?.optString("habit_id")
                    startActivity(Intent(this@BotanyApplication, MainActivity::class.java)
                        .putExtra("habit_id", habitId).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP))
                }
            })
        }
        WorkManager.getInstance(this).enqueueUniquePeriodicWork("garden-reminders", ExistingPeriodicWorkPolicy.KEEP,
            PeriodicWorkRequestBuilder<GardenReminderWorker>(15, TimeUnit.MINUTES).build())
    }
}
