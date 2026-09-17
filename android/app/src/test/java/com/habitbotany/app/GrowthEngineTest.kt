package com.habitbotany.app

import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class GrowthEngineTest {
    private val start = LocalDate.of(2026, 1, 1)
    private fun habit(count: Int) = Habit("test", "Read", Species.BAMBOO, start,
        completions = (0 until count).map { start.plusDays(it.toLong()) }.toSet())
    @Test fun seedNeedsTwoConsecutiveDays() {
        assertEquals(0, GrowthEngine.calculate(habit(1), start).stage)
        assertEquals(1, GrowthEngine.calculate(habit(2), start.plusDays(1)).stage)
        val broken = habit(1).copy(completions = setOf(start, start.plusDays(2)))
        assertEquals(0, GrowthEngine.calculate(broken, start.plusDays(2)).stage)
    }
    @Test fun stageWindowsAndNinetyDayLegendary() {
        listOf(2 to 1, 7 to 2, 17 to 3, 32 to 4, 57 to 5, 77 to 6, 90 to 7).forEach { (days, stage) ->
            assertEquals("completion $days", stage, GrowthEngine.calculate(habit(days), start.plusDays(days - 1L)).stage)
        }
    }
    @Test fun missedDaysNeverRetreatMoreThanOneStage() {
        val growth = GrowthEngine.calculate(habit(32), start.plusDays(365))
        assertEquals(4, growth.highestStage)
        assertEquals(3, growth.stage)
        assertEquals(0, growth.streak)
    }
    @Test fun todayIsNotAMissedDay() {
        val growth = GrowthEngine.calculate(habit(2), start.plusDays(2))
        assertEquals(2, growth.streak)
        assertEquals(0, growth.missed)
    }
    @Test fun unscheduledDaysPreserveHabitStreak() {
        val monday = LocalDate.of(2026, 1, 5)
        val weekdays = Habit("w", "Work", Species.MONEY_TREE, monday, days = (1..5).toSet(),
            completions = (0L..4L).map(monday::plusDays).toSet())
        assertEquals(5, GrowthEngine.calculate(weekdays, monday.plusDays(7)).streak)
        assertEquals(0, GrowthEngine.calculate(weekdays, monday.plusDays(7)).missed)
    }
    @Test fun duplicatesDoNotGrowPlantsTwice() {
        val h = habit(2).copy(completions = habit(2).completions + start)
        assertEquals(2, GrowthEngine.calculate(h, start.plusDays(1)).total)
    }
    @Test fun recentReturnRecoversWilt() {
        val h = habit(7).copy(completions = habit(7).completions + start.plusDays(8))
        assertEquals(0f, GrowthEngine.calculate(h, start.plusDays(8)).wilt, 0f)
    }
    @Test fun archivalFreezesGrowthAndKeepsMemorial() {
        val h = habit(17).copy(archivedDay = start.plusDays(16))
        val growth = GrowthEngine.calculate(h, start.plusYears(1))
        assertEquals(3, growth.stage)
        assertEquals(1f, growth.wilt, 0f)
    }
    @Test fun futureCompletionsAreIgnored() {
        assertEquals(1, GrowthEngine.calculate(habit(90), start).total)
    }
    @Test fun scheduleEditsDoNotRewritePreviousCompletions() {
        val original=habit(7)
        val changed=original.copy(days=setOf(1),scheduleChanges=mapOf(start.plusDays(7) to setOf(1)))
        assertEquals(7,GrowthEngine.calculate(changed,start.plusDays(6)).total)
        assertEquals(2,GrowthEngine.calculate(changed,start.plusDays(6)).stage)
    }
    @Test fun graceProtectsStreakWithoutEarningGrowth() {
        val h=habit(7).copy(graceDays=setOf(start.plusDays(7)))
        val growth=GrowthEngine.calculate(h,start.plusDays(8))
        assertEquals(8,growth.streak)
        assertEquals(7,growth.total)
        assertEquals(0f,growth.progress,0f)
    }
    @Test fun graceCannotUnlockLegendary() {
        val h=habit(90).copy(completions=habit(90).completions-start.plusDays(50),graceDays=setOf(start.plusDays(50)))
        assertTrue(GrowthEngine.calculate(h,start.plusDays(89)).stage<7)
    }
    @Test fun weeklyHabitsCanGrowOnTheirChosenRhythm() {
        val monday=LocalDate.of(2026,1,5)
        val weekly=Habit("weekly","Call a friend",Species.CHERRY,monday,days=setOf(1),completions=(0L..6L).map { monday.plusWeeks(it) }.toSet())
        val growth=GrowthEngine.calculate(weekly,monday.plusWeeks(6))
        assertEquals(2,growth.stage)
        assertEquals(7,growth.streak)
        assertEquals(7,growth.total)
    }
}
