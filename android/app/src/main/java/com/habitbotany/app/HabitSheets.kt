@file:OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class, androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
package com.habitbotany.app

import android.Manifest
import android.app.TimePickerDialog
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.*
import androidx.core.content.ContextCompat
import java.time.LocalDate
import java.time.LocalTime
import java.time.format.DateTimeFormatter

@Composable
fun HabitForm(editing:Habit?,ownedSeeds:Set<String>,onSave:(String,Species,Set<Int>,Int,Boolean,String)->Unit,onArchive:(Habit)->Unit) {
    var name by rememberSaveable(editing?.id) { mutableStateOf(editing?.name ?: "") }
    var speciesName by rememberSaveable(editing?.id) { mutableStateOf(editing?.species?.name ?: Species.SUNFLOWER.name) }
    val species=Species.valueOf(speciesName)
    var days by remember { mutableStateOf(editing?.days ?: (1..7).toSet()) }
    var minute by rememberSaveable { mutableIntStateOf(editing?.reminderMinute ?: 480) }
    var reminders by rememberSaveable { mutableStateOf(editing?.reminders ?: false) }
    var variety by rememberSaveable { mutableStateOf(editing?.variety ?: "classic") }
    var error by remember { mutableStateOf<String?>(null) }
    var confirmArchive by remember { mutableStateOf(false) }
    val context=LocalContext.current
    val permission=rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        reminders=granted
        if(!granted) error="Reminders are off. You can enable notifications in Android settings anytime."
    }
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).imePadding().padding(start=26.dp,end=26.dp,bottom=30.dp)) {
        Eyebrow(if(editing==null) "A SMALL BEGINNING" else "TEND TO YOUR HABIT")
        Text(if(editing==null) "Choose your first seed." else "Habit settings",style=MaterialTheme.typography.headlineMedium,modifier=Modifier.padding(top=8.dp))
        Text(if(editing==null) "Give a daily intention a place to grow." else "Make this habit work for you.",color=Quiet,modifier=Modifier.padding(top=7.dp),fontSize=13.sp)
        if(editing==null) {
            Box(Modifier.fillMaxWidth().height(155.dp),contentAlignment=Alignment.Center) {
                PlantArt(species,6,Modifier.width(180.dp).fillMaxHeight(),variety=variety)
            }
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.Center) {
                Text(species.title,fontFamily=FontFamily.Serif,fontSize=19.sp)
                Text("  ·  ${species.intention}",fontSize=11.sp,color=Quiet,modifier=Modifier.align(Alignment.CenterVertically))
            }
            Spacer(Modifier.height(17.dp))
            Row(Modifier.horizontalScroll(rememberScrollState()),horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                Species.entries.forEach { item ->
                    FilterChip(selected=species==item,onClick={speciesName=item.name;variety="classic"},label={Text(item.category,fontSize=12.sp)},leadingIcon={Box(Modifier.size(8.dp).background(Color(item.hex),CircleShape))},shape=RoundedCornerShape(20.dp))
                }
            }
        }
        Spacer(Modifier.height(18.dp))
        OutlinedTextField(name,{name=it.take(60);error=null},modifier=Modifier.fillMaxWidth(),label={Text("Your habit")},placeholder={Text(when(species) { Species.SUNFLOWER->"Go for a morning walk";Species.LOTUS->"Breathe for five minutes";Species.BAMBOO->"Read 20 pages";else->"One small thing, just for you" })},singleLine=true,shape=RoundedCornerShape(14.dp))
        Spacer(Modifier.height(20.dp))
        Eyebrow("MAKE IT A RHYTHM")
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(8.dp)) {
            FilterChip(selected=days==(1..7).toSet(),onClick={days=(1..7).toSet()},label={Text("Every day")},shape=RoundedCornerShape(20.dp))
            FilterChip(selected=days==(1..5).toSet(),onClick={days=(1..5).toSet()},label={Text("Weekdays")},shape=RoundedCornerShape(20.dp))
        }
        Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceBetween) {
            listOf("M","T","W","T","F","S","S").forEachIndexed { i,label ->
                val chosen=i+1 in days
                Box(Modifier.size(42.dp).clip(CircleShape).background(if(chosen) Moss else Color(0xFFECEEE3)).clickable { days=if(chosen) days-(i+1) else days+(i+1) }
                    .semantics { contentDescription="${java.time.DayOfWeek.of(i+1).name.lowercase()}, ${if(chosen) "selected" else "not selected"}" },contentAlignment=Alignment.Center) {
                    Text(label,color=if(chosen) Color.White else Quiet,fontSize=12.sp)
                }
            }
        }
        Spacer(Modifier.height(22.dp))
        if(editing!=null && days!=editing.days) Text("The new rhythm starts tomorrow. Your past history stays as it was.",fontSize=11.sp,color=Quiet,modifier=Modifier.padding(bottom=12.dp))
        HorizontalDivider(color=Line)
        Row(Modifier.fillMaxWidth().padding(vertical=9.dp),verticalAlignment=Alignment.CenterVertically) {
            Icon(Icons.Outlined.NotificationsNone,null,tint=Moss,modifier=Modifier.size(21.dp))
            Column(Modifier.weight(1f).padding(start=12.dp)) {
                Text("A gentle reminder",fontSize=14.sp)
                Text("A little nudge, when you need it.",fontSize=11.sp,color=Quiet)
            }
            Switch(checked=reminders,onCheckedChange={ wanted ->
                if(wanted && Build.VERSION.SDK_INT>=33 && ContextCompat.checkSelfPermission(context,Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED) permission.launch(Manifest.permission.POST_NOTIFICATIONS)
                else reminders=wanted
            })
        }
        if(reminders) TextButton(onClick={TimePickerDialog(context,{_,h,m->minute=h*60+m},minute/60,minute%60,false).show()}) {
            Icon(Icons.Outlined.Schedule,null,Modifier.size(17.dp));Text("  Around ${LocalTime.of(minute/60,minute%60).format(DateTimeFormatter.ofPattern("h:mm a"))}")
        }
        if(species==Species.ORCHID && editing==null) {
            Eyebrow("ORCHID VARIETY")
            Row(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                listOf("classic" to "Rose", "ivory" to "Ivory", "violet" to "Violet").forEach { (id,label) -> FilterChip(variety==id,{variety=id},label={Text(label)}) }
            }
        }
        if(ownedSeeds.isNotEmpty() && editing==null) {
            Eyebrow("YOUR RARE SEEDS")
            FlowRow(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                ownedSeeds.forEach { seed -> FilterChip(variety==seed,{variety=seed;speciesName=when(seed) {"ghost_orchid"->Species.ORCHID.name;"eucalyptus"->Species.MONEY_TREE.name;else->Species.SUCCULENT.name}},label={Text(seed.replace('_',' '),fontSize=11.sp)}) }
            }
        }
        error?.let { Text(it,color=Clay,fontSize=12.sp,modifier=Modifier.padding(vertical=8.dp)) }
        Spacer(Modifier.height(16.dp))
        PrimaryButton(if(editing==null) "Plant it" else "Save changes",Icons.Outlined.Spa,{
            if(name.isBlank()) error="Give your habit a name first."
            else if(days.isEmpty()) error="Choose at least one day for your habit."
            else onSave(name,species,days,minute,reminders,variety)
        })
        if(editing!=null && editing.archivedDay==null) TextButton(onClick={confirmArchive=true},modifier=Modifier.fillMaxWidth()) { Text("Archive this habit",color=Clay,fontSize=12.sp) }
        else if(editing==null) Text("No perfect streaks required. Just a little care.",fontSize=11.sp,color=Quiet,textAlign=TextAlign.Center,modifier=Modifier.fillMaxWidth().padding(top=13.dp))
    }
    if(confirmArchive && editing!=null) AlertDialog(onDismissRequest={confirmArchive=false},containerColor=Parchment,
        title={Text("Let this chapter rest",fontFamily=FontFamily.Serif)},text={Text("Your plant will remain as a dried memorial. Its history stays with you, and its reminders stop.")},
        confirmButton={TextButton(onClick={onArchive(editing);confirmArchive=false}) { Text("Archive habit") }},dismissButton={TextButton(onClick={confirmArchive=false}) { Text("Keep tending") }})
}

@Composable
fun HabitDetail(habit:Habit,today:LocalDate,pro:Boolean,watering:Boolean,onWater:()->Unit,onUndo:()->Unit,onEdit:()->Unit,onPro:()->Unit,onGrace:()->Unit) {
    val growth=remember(habit,today) { GrowthEngine.calculate(habit,today) }
    var historyOffset by remember { mutableIntStateOf(0) }
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start=27.dp,end=27.dp,bottom=28.dp),horizontalAlignment=Alignment.CenterHorizontally) {
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
            Eyebrow("${habit.species.title.uppercase()} · ${growth.stageName.uppercase()}")
            Spacer(Modifier.weight(1f))
            RoundAction(Icons.Outlined.Settings,"Habit settings",onEdit)
        }
        PlantArt(habit.species,growth.stage,Modifier.fillMaxWidth().height(200.dp),growth.wilt,watering,habit.variety)
        Text(habit.name,style=MaterialTheme.typography.headlineMedium,textAlign=TextAlign.Center,modifier=Modifier.padding(top=8.dp))
        Text(habit.scheduleLabel(),fontSize=12.sp,color=Quiet,modifier=Modifier.padding(top=7.dp))
        Row(Modifier.padding(top=19.dp,bottom=22.dp),horizontalArrangement=Arrangement.spacedBy(32.dp),verticalAlignment=Alignment.CenterVertically) {
            Column(horizontalAlignment=Alignment.CenterHorizontally) { Text("${growth.streak}",fontFamily=FontFamily.Serif,fontSize=28.sp);Text("day streak",fontSize=11.sp,color=Quiet) }
            Box(Modifier.width(1.dp).height(33.dp).background(Line))
            Column(horizontalAlignment=Alignment.CenterHorizontally) { Text("${growth.total}",fontFamily=FontFamily.Serif,fontSize=28.sp);Text("times tended",fontSize=11.sp,color=Quiet) }
        }
        Row(Modifier.fillMaxWidth()) { Text(growth.stageName,fontSize=11.sp,color=Moss);Spacer(Modifier.weight(1f));Text(if(growth.stage==7) "A rare specimen" else "Next: ${growth.nextStageName}",fontSize=11.sp,color=Quiet) }
        LinearProgressIndicator(progress={growth.progress},modifier=Modifier.fillMaxWidth().padding(top=9.dp,bottom=11.dp).height(5.dp).clip(CircleShape),color=Moss,trackColor=Line)
        Text(if(habit.archivedDay!=null) "A quiet reminder of a chapter you grew through." else if(growth.wilt>0) "Still here. A little care will help it recover." else if(growth.stage==0) "Two days of care will wake your little seed." else "Growing at your own pace. Every small effort matters.",fontSize=12.sp,color=Quiet,textAlign=TextAlign.Center)
        Spacer(Modifier.height(22.dp))
        PrimaryButton(when {habit.archivedDay!=null->"A garden memory";habit.watered(today)->"Watered for today";!habit.scheduled(today)->"Rest day — see you next time";else->"Water today"},
            if(habit.watered(today)) Icons.Outlined.Check else Icons.Outlined.WaterDrop,onWater,
            enabled=habit.archivedDay==null && habit.scheduled(today) && !habit.watered(today))
        if(habit.watered(today) && habit.archivedDay==null) TextButton(onClick=onUndo) { Text("Watered by mistake? Undo",fontSize=11.sp,color=Quiet) }
        if(pro && habit.archivedDay==null && habit.scheduled(today.minusDays(1)) && !habit.watered(today.minusDays(1)) && today.minusDays(1) !in habit.graceDays) TextButton(onClick=onGrace) { Text("Use a grace day for yesterday",fontSize=11.sp) }
        Spacer(Modifier.height(24.dp))
        HorizontalDivider(color=Line)
        Row(Modifier.fillMaxWidth().padding(top=18.dp,bottom=12.dp),verticalAlignment=Alignment.CenterVertically) {
            Text("Little moments, adding up",fontFamily=FontFamily.Serif,fontSize=20.sp,modifier=Modifier.weight(1f))
            if(pro) {
                IconButton(onClick={historyOffset++},enabled=today.minusDays((historyOffset+1)*28L)>habit.createdDay,modifier=Modifier.size(32.dp)) { Icon(Icons.Outlined.ChevronLeft,"Earlier history") }
                IconButton(onClick={historyOffset--},enabled=historyOffset>0,modifier=Modifier.size(32.dp)) { Icon(Icons.Outlined.ChevronRight,"Newer history") }
            }
        }
        CalendarGrid(habit,today,if(pro) 4 else 2,historyOffset)
        if(!pro) TextButton(onClick=onPro) { Icon(Icons.Outlined.LockOpen,null,Modifier.size(13.dp));Text("  Keep your full story with Pro",fontSize=11.sp) }
    }
}

@Composable
private fun CalendarGrid(habit:Habit,today:LocalDate,weeks:Int,offset:Int) {
    val last=today.plusDays((7-today.dayOfWeek.value).toLong()).minusDays(offset*28L)
    val first=last.minusDays(weeks*7L-1)
    Text("${first.format(DateTimeFormatter.ofPattern("MMM d"))} – ${last.format(DateTimeFormatter.ofPattern("MMM d, yyyy"))}",fontSize=11.sp,color=Quiet,modifier=Modifier.fillMaxWidth().padding(bottom=12.dp))
    Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.SpaceAround) { listOf("M","T","W","T","F","S","S").forEach { Text(it,fontSize=10.sp,color=Quiet,modifier=Modifier.width(32.dp),textAlign=TextAlign.Center) } }
    repeat(weeks) { row ->
        Row(Modifier.fillMaxWidth().padding(top=8.dp),horizontalArrangement=Arrangement.SpaceAround) {
            repeat(7) { col ->
                val date=first.plusDays((row*7+col).toLong())
                val complete=habit.watered(date)
                val grace=date in habit.graceDays
                val future=date>today||date<habit.createdDay
                Box(Modifier.size(32.dp).clip(CircleShape).background(if(complete) Moss else if(future) Color(0xFFEDEFE6) else Color.Transparent)
                    .then(if(date==today) Modifier.border(1.dp,Moss,CircleShape) else if(!complete&&!future&&habit.scheduled(date)) Modifier.border(1.dp,Line,CircleShape) else Modifier)
                    .semantics { contentDescription="$date, ${if(complete) "watered" else if(future) "not applicable" else if(!habit.scheduled(date)) "rest day" else "not watered"}" },contentAlignment=Alignment.Center) {
                    Text(if(grace) "♡" else "${date.dayOfMonth}",fontSize=11.sp,color=if(complete) Color.White else if(future) Color(0xFFBDC2B5) else Quiet)
                }
            }
        }
    }
    Row(Modifier.fillMaxWidth().padding(top=14.dp),horizontalArrangement=Arrangement.Center,verticalAlignment=Alignment.CenterVertically) {
        Box(Modifier.size(6.dp).background(Moss,CircleShape));Text("  Watered    ",fontSize=10.sp,color=Quiet)
        Box(Modifier.size(6.dp).border(1.dp,Line,CircleShape));Text("  Another chance to grow",fontSize=10.sp,color=Quiet)
    }
}

@Composable
fun HabitList(state:GardenUiState,onSelect:(String)->Unit,onWater:(Habit)->Unit,onAdd:()->Unit) {
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start=25.dp,end=25.dp,bottom=30.dp)) {
        Eyebrow("YOUR DAILY RITUALS")
        Text("Today’s tending",style=MaterialTheme.typography.headlineMedium,modifier=Modifier.padding(top=7.dp,bottom=8.dp))
        Text("${state.completed} of ${state.due.size} watered. A little effort is enough.",color=Quiet,fontSize=13.sp)
        Spacer(Modifier.height(16.dp))
        state.active.forEach { habit ->
            Row(Modifier.fillMaxWidth().padding(vertical=5.dp).clip(RoundedCornerShape(16.dp)).background(Color(0xFFEEF0E5)).clickable { onSelect(habit.id) }.padding(9.dp),verticalAlignment=Alignment.CenterVertically) {
                PlantArt(habit.species,GrowthEngine.calculate(habit,state.today).stage,Modifier.size(64.dp))
                Column(Modifier.weight(1f).padding(start=8.dp)) {
                    Text(habit.name,fontFamily=FontFamily.Serif,fontSize=18.sp)
                    Text("${GrowthEngine.calculate(habit,state.today).streak} day streak · ${habit.species.title}",fontSize=11.sp,color=Quiet,modifier=Modifier.padding(top=5.dp))
                    if(!habit.scheduled(state.today)) Text("Rest day",fontSize=11.sp,color=Quiet)
                }
                IconButton(onClick={onWater(habit)},enabled=habit.scheduled(state.today)&&!habit.watered(state.today)) {
                    Icon(if(habit.watered(state.today)) Icons.Outlined.CheckCircle else Icons.Outlined.WaterDrop,"Water ${habit.name}",tint=Moss,modifier=Modifier.size(22.dp))
                }
            }
        }
        Spacer(Modifier.height(16.dp))
        PrimaryButton("Plant another habit",Icons.Outlined.Add,onAdd)
    }
}

@Composable
fun ArchiveScreen(state:GardenUiState,onSelect:(String)->Unit) {
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(26.dp)) {
        Eyebrow("CHAPTERS YOU’VE GROWN THROUGH")
        Text("Garden memories",style=MaterialTheme.typography.headlineMedium,modifier=Modifier.padding(vertical=12.dp))
        val archived=state.habits.filter { it.archivedDay!=null }
        if(archived.isEmpty()) Text("When a habit’s chapter ends, its plant and story will stay here.",color=Quiet)
        archived.forEach { habit ->
            Row(Modifier.fillMaxWidth().clickable { onSelect(habit.id) },verticalAlignment=Alignment.CenterVertically) {
                PlantArt(habit.species,GrowthEngine.calculate(habit,state.today).stage,Modifier.size(90.dp),wilt=1f)
                Column { Text(habit.name,fontFamily=FontFamily.Serif,fontSize=19.sp);Text("Resting since ${habit.archivedDay}",color=Quiet,fontSize=12.sp) }
            }
        }
    }
}
