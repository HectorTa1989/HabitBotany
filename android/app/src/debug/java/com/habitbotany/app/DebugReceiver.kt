package com.habitbotany.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import java.time.LocalDate

/**
 * Debug-only adb hooks for testing on an emulator. Examples:
 *
 *   am broadcast -n com.habitbotany.app/.DebugReceiver -a com.habitbotany.debug.COMMAND \
 *       --es plant "Read 20 pages" --es id read --es species BAMBOO --es created 2026-09-01 --es days 1,2,3,4,5,6,7
 *   ... --es water read --es from 2026-09-01 --es to 2026-09-13 --es skip 2026-09-05   (id or name)
 *   ... --ez remind true      (runs the reminder worker now)
 *   ... --ez resetStore true  (clears the local test store's purchases)
 *   ... --ez dump true        (logs every habit with its growth)
 *
 * Habits and waterings go through GardenRepository.save() / water(), the same calls the app makes.
 */
class DebugReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext as BotanyApplication
        val pending = goAsync()
        CoroutineScope(Dispatchers.IO).launch {
            try {
                intent.getStringExtra("plant")?.let { name ->
                    val days = intent.getStringExtra("days")?.split(",")?.map(String::toInt)?.toSet() ?: (1..7).toSet()
                    app.repository.save(Habit(intent.getStringExtra("id") ?: name.lowercase().replace(' ', '-'), name,
                        Species.valueOf(intent.getStringExtra("species") ?: "SUCCULENT"),
                        LocalDate.parse(intent.getStringExtra("created") ?: LocalDate.now().toString()), days,
                        intent.getIntExtra("minute", 8 * 60), intent.getBooleanExtra("reminders", false),
                        intent.getStringExtra("archived")?.let(LocalDate::parse), variety = intent.getStringExtra("variety") ?: "classic"))
                    app.getSharedPreferences("garden_preferences", 0).edit().putBoolean("onboarded", true).apply()
                }
                intent.getStringExtra("water")?.let { key ->
                    val habit = app.repository.all().first { it.id == key || it.name == key }
                    val id = habit.id
                    val skip = intent.getStringExtra("skip")?.split(",")?.filter(String::isNotBlank)?.map(LocalDate::parse)?.toSet().orEmpty()
                    var day = LocalDate.parse(intent.getStringExtra("from"))
                    val to = LocalDate.parse(intent.getStringExtra("to"))
                    while (!day.isAfter(to)) {
                        if (day !in skip && habit.scheduled(day)) app.repository.water(id, day)
                        day = day.plusDays(1)
                    }
                }
                if (intent.getBooleanExtra("resetStore", false)) app.store.resetTestStore()
                if (intent.getBooleanExtra("remind", false)) {
                    app.getSharedPreferences("reminder_delivery", 0).edit().clear().apply()
                    WorkManager.getInstance(app).enqueue(OneTimeWorkRequestBuilder<GardenReminderWorker>().build())
                }
                if (intent.getBooleanExtra("widget", false)) GardenWidget.updateAll(app)
                if (intent.getBooleanExtra("dump", false)) {
                    val today = LocalDate.now()
                    app.repository.all().forEach { h ->
                        val g = GrowthEngine.calculate(h, today)
                        Log.i(TAG, "${h.id} '${h.name}' ${h.species} ${h.variety} stage=${g.stageName} progress=${"%.2f".format(g.progress)} streak=${g.streak} total=${g.total} wilt=${"%.2f".format(g.wilt)} archived=${h.archivedDay}")
                    }
                    Log.i(TAG, "store=${app.store.state.value.copy(packages = emptyList(), seeds = emptyList())}")
                }
                Log.i(TAG, "ok ${intent.extras?.keySet()}")
            } catch (e: Exception) {
                Log.e(TAG, "failed", e)
            } finally {
                pending.finish()
            }
        }
    }

    companion object { private const val TAG = "HabitBotanyDebug" }
}
