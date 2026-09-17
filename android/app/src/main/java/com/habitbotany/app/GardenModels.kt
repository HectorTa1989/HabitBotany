package com.habitbotany.app

import java.time.LocalDate
import java.time.temporal.ChronoUnit

enum class Species(val title: String, val category: String, val intention: String, val hex: Long) {
    SUNFLOWER("Sunflower", "Movement", "Move your body", 0xFFE7B84E),
    LOTUS("Lotus", "Mindfulness", "Find a little stillness", 0xFFD7A2AC),
    BAMBOO("Bamboo", "Learning", "Make room to learn", 0xFF6E8A58),
    LAVENDER("Lavender", "Rest", "Rest is productive, too", 0xFF9A87AF),
    ORCHID("Orchid", "Creativity", "Create something small", 0xFFC895AD),
    CHERRY("Cherry blossom", "Connection", "Nurture your connections", 0xFFE2ADB5),
    MONEY_TREE("Money tree", "Work & money", "Invest in your future", 0xFF6B9263),
    SUCCULENT("Succulent", "Your own", "Grow in your own way", 0xFF85A69B)
}

data class Habit(
    val id: String,
    val name: String,
    val species: Species,
    val createdDay: LocalDate,
    val days: Set<Int> = (1..7).toSet(),
    val reminderMinute: Int = 8 * 60,
    val reminders: Boolean = false,
    val archivedDay: LocalDate? = null,
    val completions: Set<LocalDate> = emptySet(),
    val variety: String = "classic",
    val graceDays: Set<LocalDate> = emptySet(),
    val initialDays: Set<Int> = days,
    val scheduleChanges: Map<LocalDate, Set<Int>> = emptyMap()
) {
    fun scheduled(date: LocalDate): Boolean {
        val schedule=scheduleChanges.entries.filter { it.key<=date }.maxByOrNull { it.key }?.value ?: initialDays
        return date.dayOfWeek.value in schedule && !date.isBefore(createdDay)
    }
    fun watered(date: LocalDate) = date in completions
}

data class Growth(
    val stage: Int,
    val progress: Float,
    val streak: Int,
    val total: Int,
    val missed: Int,
    val wilt: Float,
    val highestStage: Int
) {
    val stageName get() = stages[stage]
    val nextStageName get() = stages[(highestStage + 1).coerceAtMost(7)]
    companion object { val stages = listOf("Seed", "Sprout", "Seedling", "Growing", "Established", "Flowering", "Full bloom", "Rare specimen") }
}

/** Pure deterministic replay. No clock reads or database mutations; safe for widgets and tests.
 * Stage requirements are evaluated within each stage, using scheduled-opportunity windows.
 * Missed scheduled days lose half a point; dormancy can retreat at most one attained stage.
 * Seven-day bonuses fill half the progress meter but never bypass a completion-window requirement.
 */
object GrowthEngine {
    private val required = intArrayOf(2, 5, 10, 15, 25, 20)
    private val windows = intArrayOf(2, 7, 14, 21, 35, 28)
    fun calculate(habit: Habit, today: LocalDate): Growth {
        val end = minOf(today, habit.archivedDay ?: today)
        if (end < habit.createdDay) return Growth(0, 0f, 0, 0, 0, 0f, 0)
        var attained = 0
        var points = 0f
        var stageStart = habit.createdDay
        var streak = 0
        var calendarStreak = 0
        var missed = 0
        var day = habit.createdDay
        var total = 0
        val stageCompletions = ArrayDeque<LocalDate>()
        while (!day.isAfter(end)) {
            val complete = habit.watered(day) && habit.scheduled(day)
            if (complete) {
                total++
                streak++
                calendarStreak++
                missed = 0
                points += 1f
                stageCompletions.addLast(day)
                if (streak % 7 == 0 && attained < 6) points += required[attained] / 2f
                if (attained < 6) {
                    var start = day
                    var opportunities = 1
                    while(opportunities < windows[attained] && start > stageStart) {
                        start = start.minusDays(1)
                        if(habit.scheduled(start)) opportunities++
                    }
                    while (stageCompletions.isNotEmpty() && stageCompletions.first() < start) stageCompletions.removeFirst()
                    val eligible = if (attained == 0) streak >= 2 else stageCompletions.size >= required[attained]
                    if (eligible && points >= required[attained]) {
                        attained++
                        points = 0f
                        stageStart = day.plusDays(1)
                        stageCompletions.clear()
                    }
                }
                if (calendarStreak >= (if (habit.variety == "corpse_flower") 180 else 90)) attained = 7
            } else if (day in habit.graceDays && habit.scheduled(day)) {
                // Grace protects an ordinary streak, but earns no growth or legendary credit.
                streak++
                calendarStreak = 0
                missed = 0
            } else if (day < today) {
                calendarStreak = 0
                if (habit.scheduled(day)) {
                    streak = 0
                    missed++
                    points -= .5f
                }
            }
            day = day.plusDays(1)
        }
        val stage = if (missed > 0 && points < 0) (attained - 1).coerceAtLeast(0) else attained
        val progress = when {
            attained == 7 -> 1f
            attained == 6 -> calendarStreak / (if (habit.variety == "corpse_flower") 180f else 90f)
            else -> points / required[attained]
        }.coerceIn(0f, 1f)
        return Growth(stage, progress, streak, total, missed,
            if (habit.archivedDay != null) 1f else (missed / 7f).coerceIn(0f, 1f), attained)
    }
}

fun sampleGarden(today: LocalDate): List<Habit> = listOf(
    Triple("Morning movement", Species.SUNFLOWER, 79),
    Triple("A mindful moment", Species.LOTUS, 45),
    Triple("Read a few pages", Species.BAMBOO, 25),
    Triple("An earlier bedtime", Species.LAVENDER, 61),
    Triple("Make something", Species.ORCHID, 80)
).mapIndexed { index, (name, species, count) ->
    Habit("sample-$index", name, species, today.minusDays(count.toLong()),
        completions = (1..count).map { today.minusDays(it.toLong()) }.toSet())
}

fun Habit.scheduleLabel(): String = when (days) {
    (1..7).toSet() -> "Every day"
    (1..5).toSet() -> "Weekdays"
    else -> days.sorted().joinToString(" · ") { java.time.DayOfWeek.of(it).name.take(3).lowercase().replaceFirstChar(Char::uppercase) }
}
