package com.habitbotany.app

import androidx.room.*
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import java.time.LocalDate

@Entity(tableName = "habits")
data class HabitEntity(
    @PrimaryKey val id: String,
    val name: String,
    val species: String,
    val createdDay: Long,
    val days: String,
    val reminderMinute: Int,
    val reminders: Boolean,
    val archivedDay: Long? = null,
    val variety: String = "classic",
    val initialDays: String = days,
    val scheduleChanges: String = ""
)

@Entity(tableName = "completions", primaryKeys = ["habitId", "day"],
    foreignKeys = [ForeignKey(entity = HabitEntity::class, parentColumns = ["id"], childColumns = ["habitId"], onDelete = ForeignKey.CASCADE)])
data class CompletionEntity(val habitId: String, val day: Long, val kind: String = "water")

data class HabitWithCompletions(
    @Embedded val habit: HabitEntity,
    @Relation(parentColumn = "id", entityColumn = "habitId") val completions: List<CompletionEntity>
) {
    fun model() = Habit(habit.id, habit.name, Species.valueOf(habit.species), LocalDate.ofEpochDay(habit.createdDay),
        habit.days.split(",").mapNotNull { it.toIntOrNull() }.toSet(), habit.reminderMinute, habit.reminders,
        habit.archivedDay?.let(LocalDate::ofEpochDay), completions.filter { it.kind=="water" }.map { LocalDate.ofEpochDay(it.day) }.toSet(), habit.variety,
        completions.filter { it.kind=="grace" }.map { LocalDate.ofEpochDay(it.day) }.toSet(), habit.initialDays.split(",").mapNotNull(String::toIntOrNull).toSet(),
        habit.scheduleChanges.split(";").filter { it.contains(":") }.associate { record -> record.split(":").let { LocalDate.ofEpochDay(it[0].toLong()) to it[1].split(",").map(String::toInt).toSet() } })
}

@Dao
interface GardenDao {
    @Transaction @Query("SELECT * FROM habits ORDER BY createdDay, rowid") fun observe(): Flow<List<HabitWithCompletions>>
    @Transaction @Query("SELECT * FROM habits ORDER BY createdDay, rowid") suspend fun all(): List<HabitWithCompletions>
    @Upsert suspend fun save(habit: HabitEntity)
    @Insert(onConflict = OnConflictStrategy.IGNORE) suspend fun water(completion: CompletionEntity): Long
    @Query("DELETE FROM completions WHERE habitId = :habitId AND day = :day") suspend fun undo(habitId: String, day: Long)
    @Query("SELECT COUNT(*) FROM completions WHERE kind = 'grace' AND day BETWEEN :first AND :last") suspend fun graceCount(first: Long, last: Long): Int
    @Transaction suspend fun useGrace(habitId: String, day: Long, first: Long, last: Long): Boolean {
        if(graceCount(first,last)>0) return false
        return water(CompletionEntity(habitId,day,"grace")) != -1L
    }
}

@Database(entities = [HabitEntity::class, CompletionEntity::class], version = 1, exportSchema = true)
abstract class GardenDatabase : RoomDatabase() { abstract fun garden(): GardenDao }

class GardenRepository(private val dao: GardenDao) {
    val habits = dao.observe().map { it.map(HabitWithCompletions::model) }
    suspend fun all() = dao.all().map(HabitWithCompletions::model)
    suspend fun save(habit: Habit) = dao.save(HabitEntity(habit.id, habit.name, habit.species.name,
        habit.createdDay.toEpochDay(), habit.days.sorted().joinToString(","), habit.reminderMinute,
        habit.reminders, habit.archivedDay?.toEpochDay(), habit.variety, habit.initialDays.sorted().joinToString(","),
        habit.scheduleChanges.entries.sortedBy { it.key }.joinToString(";") { "${it.key.toEpochDay()}:${it.value.sorted().joinToString(",")}" }))
    suspend fun water(id: String, day: LocalDate) = dao.water(CompletionEntity(id, day.toEpochDay())) != -1L
    suspend fun undo(id: String, day: LocalDate) = dao.undo(id, day.toEpochDay())
    suspend fun grace(id: String, day: LocalDate): Boolean = dao.useGrace(id, day.toEpochDay(),day.withDayOfMonth(1).toEpochDay(),day.withDayOfMonth(day.lengthOfMonth()).toEpochDay())
}
