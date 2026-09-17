package com.habitbotany.app

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.*
import kotlinx.coroutines.launch
import java.time.LocalDate
import java.time.LocalTime
import java.util.UUID

data class GardenUiState(
    val loading: Boolean = true,
    val habits: List<Habit> = emptyList(),
    val today: LocalDate = LocalDate.now(),
    val clockHour: Int = LocalTime.now().hour,
    val onboarded: Boolean = false,
    val demo: Boolean = false,
    val selectedId: String? = null,
    val wateringId: String? = null,
    val milestone: Pair<String, Int>? = null,
    val message: String? = null,
    val theme: String = "Natural"
) {
    val active get() = habits.filter { it.archivedDay == null }
    val due get() = active.filter { it.scheduled(today) }
    val completed get() = due.count { it.watered(today) }
}

class GardenViewModel(application: Application) : AndroidViewModel(application) {
    private val app = application as BotanyApplication
    private val prefs = app.getSharedPreferences("garden_preferences", 0)
    private val mutable = MutableStateFlow(GardenUiState(onboarded = prefs.getBoolean("onboarded", false), theme = prefs.getString("theme", "Natural")!!))
    val state = mutable.asStateFlow()
    val store = app.store
    private var persisted = emptyList<Habit>()
    init {
        viewModelScope.launch {
            app.repository.habits.collect { habits ->
                persisted = habits
                if(!mutable.value.demo) mutable.value = mutable.value.copy(habits = habits, loading = false)
            }
        }
        viewModelScope.launch {
            while(true) { delay(30_000); mutable.value = mutable.value.copy(today = LocalDate.now(), clockHour = LocalTime.now().hour) }
        }
    }
    fun select(id: String?) { mutable.value = mutable.value.copy(selectedId = id) }
    fun demo() { mutable.value = mutable.value.copy(demo = true, habits = sampleGarden(LocalDate.now()), loading = false, onboarded = true) }
    fun leaveDemo() { mutable.value = mutable.value.copy(demo = false, habits = persisted, selectedId = null, onboarded = prefs.getBoolean("onboarded", false)) }
    fun finishOnboarding() { prefs.edit().putBoolean("onboarded", true).apply(); mutable.value = mutable.value.copy(onboarded = true) }
    fun message(text: String?) { mutable.value = mutable.value.copy(message = text) }
    fun dismissMilestone() { mutable.value = mutable.value.copy(milestone = null) }
    fun theme(value: String) {
        prefs.edit().putString("theme", value).apply()
        mutable.value = mutable.value.copy(theme = value)
    }
    fun widgetHabit(id: String) {
        if(mutable.value.demo) { message("Choose a widget plant in your own garden."); return }
        prefs.edit().putString("widget_habit",id).apply()
        viewModelScope.launch { GardenWidget.updateAll(app); message("Your home screen plant is updated.") }
    }
    fun save(name: String, species: Species, days: Set<Int>, minute: Int, reminders: Boolean, editing: Habit? = null, variety: String = "classic") {
        if(name.isBlank() || days.isEmpty()) return
        if(editing == null && mutable.value.active.size >= 3 && !store.state.value.pro && !mutable.value.demo) {
            message("Your three free beds are planted. Explore Pro for more room."); return
        }
        val habit = editing?.copy(name = name.trim(), days = days, reminderMinute = minute, reminders = reminders,
            scheduleChanges = if(editing.days!=days) editing.scheduleChanges + (LocalDate.now().plusDays(1) to days) else editing.scheduleChanges)
            ?: Habit(UUID.randomUUID().toString(), name.trim(), species, LocalDate.now(), days, minute, reminders, variety = variety)
        if(mutable.value.demo) {
            mutable.value = mutable.value.copy(habits = mutable.value.habits.filterNot { it.id == habit.id } + habit, selectedId = habit.id)
            return
        }
        viewModelScope.launch {
            runCatching { app.repository.save(habit) }.onSuccess {
                finishOnboarding()
                mutable.value = mutable.value.copy(selectedId = habit.id, message = if(editing == null) "A small beginning. A beautiful possibility." else "Habit updated.")
                GardenWidget.updateAll(app)
            }.onFailure { message("We couldn’t save this habit. Please try again.") }
        }
    }
    fun water(habit: Habit) {
        val today = LocalDate.now()
        if(habit.watered(today) || !habit.scheduled(today) || habit.archivedDay != null) return
        viewModelScope.launch {
            val accepted = if(mutable.value.demo) {
                mutable.value = mutable.value.copy(habits = mutable.value.habits.map { if(it.id == habit.id) it.copy(completions = it.completions + today) else it }); true
            } else runCatching { app.repository.water(habit.id, today) }.getOrElse { message("Watering couldn’t be saved. Please try again."); false }
            if(!accepted) return@launch
            val growth = GrowthEngine.calculate(habit.copy(completions = habit.completions + today), today)
            mutable.value = mutable.value.copy(wateringId = habit.id,
                milestone = if(growth.streak in listOf(7,14,30,60,90,180)) habit.name to growth.streak else null,
                message = "${habit.species.title} watered. A little care goes a long way.")
            if(!mutable.value.demo) GardenWidget.updateAll(app)
            delay(2800)
            mutable.value = mutable.value.copy(wateringId = null)
        }
    }
    fun undo(habit: Habit) {
        if(mutable.value.demo) mutable.value = mutable.value.copy(habits = mutable.value.habits.map { if(it.id == habit.id) it.copy(completions = it.completions - mutable.value.today) else it })
        else viewModelScope.launch { runCatching { app.repository.undo(habit.id, LocalDate.now()); GardenWidget.updateAll(app) }.onFailure { message("We couldn’t undo that watering. Please try again.") } }
    }
    fun grace(habit: Habit) {
        if(!store.state.value.pro || habit.archivedDay!=null || mutable.value.demo) return
        val day=LocalDate.now().minusDays(1)
        if(!habit.scheduled(day)||habit.watered(day)||day in habit.graceDays) return
        viewModelScope.launch {
            runCatching { app.repository.grace(habit.id,day) }.onSuccess {
                message(if(it) "Yesterday is a grace day. Keep growing gently." else "Your grace day for this month has already been used.")
            }.onFailure { message("We couldn’t save your grace day. Please try again.") }
        }
    }
    fun archive(habit: Habit) {
        if(mutable.value.demo) mutable.value = mutable.value.copy(habits = mutable.value.habits.map { if(it.id == habit.id) it.copy(archivedDay = mutable.value.today) else it }, selectedId = null)
        else viewModelScope.launch { runCatching { app.repository.save(habit.copy(archivedDay = LocalDate.now())); select(null); GardenWidget.updateAll(app) }.onFailure { message("We couldn’t archive this habit. Please try again.") } }
    }
}
