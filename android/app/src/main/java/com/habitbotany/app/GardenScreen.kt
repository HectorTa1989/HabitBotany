@file:OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class, androidx.compose.foundation.ExperimentalFoundationApi::class)
package com.habitbotany.app

import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.gestures.detectVerticalDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.pager.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.draw.*
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.*
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import kotlinx.coroutines.launch
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.LocalDate
import java.time.LocalTime
import java.time.format.DateTimeFormatter

private val BotanicalTypography = Typography(
    displaySmall = androidx.compose.ui.text.TextStyle(fontFamily = FontFamily.Serif, fontSize = 37.sp, lineHeight = 42.sp, letterSpacing = (-1).sp),
    headlineMedium = androidx.compose.ui.text.TextStyle(fontFamily = FontFamily.Serif, fontSize = 29.sp, lineHeight = 35.sp),
    titleLarge = androidx.compose.ui.text.TextStyle(fontFamily = FontFamily.Serif, fontSize = 23.sp),
    bodyLarge = androidx.compose.ui.text.TextStyle(fontSize = 15.sp, lineHeight = 23.sp),
    bodyMedium = androidx.compose.ui.text.TextStyle(fontSize = 13.sp, lineHeight = 19.sp),
    labelLarge = androidx.compose.ui.text.TextStyle(fontSize = 14.sp, fontWeight = FontWeight.Medium)
)

@Composable
fun HabitBotanyApp(model: GardenViewModel) {
    val state by model.state.collectAsStateWithLifecycle()
    val store by model.store.state.collectAsStateWithLifecycle()
    val context=LocalContext.current
    var sheet by rememberSaveable { mutableStateOf<String?>(null) }
    var editingId by rememberSaveable { mutableStateOf<String?>(null) }
    var lightOverride by remember { mutableStateOf<GardenLight?>(null) }
    val light=lightOverride ?: GardenLight.now()
    val snackbar=remember { SnackbarHostState() }
    val scope=rememberCoroutineScope()
    var sharing by remember { mutableStateOf(false) }
    val share: (Pair<String,Int>?) -> Unit = { celebration ->
        if(!sharing) scope.launch {
            sharing=true
            runCatching { GardenSharing.share(context,state.habits,state.today,light,store.pro,state.theme,celebration) }
                .onFailure { model.message("The garden card couldn’t be shared. Please try again.") }
            sharing=false
        }
    }
    LaunchedEffect(state.message) { state.message?.let { snackbar.showSnackbar(it, duration=SnackbarDuration.Short); model.message(null) } }
    MaterialTheme(colorScheme=lightColorScheme(primary=Moss,onPrimary=Color.White,primaryContainer=Color(0xFFE4EAD8),onPrimaryContainer=Ink,background=Parchment,surface=Parchment,onSurface=Ink,onBackground=Ink,outline=Line,outlineVariant=Line,secondary=Quiet,secondaryContainer=Color(0xFFE7EDDE),onSecondaryContainer=Moss,surfaceVariant=Color(0xFFEAEDE1),onSurfaceVariant=Quiet,surfaceContainerHighest=Line,surfaceContainer=Color(0xFFEEF0E5),surfaceTint=Moss), typography=BotanicalTypography) {
        Surface(Modifier.fillMaxSize(),color=Parchment) {
            Box(Modifier.fillMaxSize().safeDrawingPadding(),contentAlignment=Alignment.TopCenter) {
                Box(Modifier.widthIn(max=650.dp).fillMaxSize()) {
                    when {
                        state.loading -> Box(Modifier.fillMaxSize(),contentAlignment=Alignment.Center) { CircularProgressIndicator(color=Moss) }
                        !state.onboarded -> WelcomeScreen(onPlant={sheet="create"},onPreview=model::demo)
                        else -> GardenHome(state,light,sharing,
                            onAdd={ if(state.active.size>=3 && !store.pro && !state.demo) sheet="shop" else { editingId=null; sheet="create" } },
                            onSelect=model::select,onWater=model::water,onList={sheet="list"},onShare={share(null)},onSettings={sheet="settings"},onShop={sheet="shop"},onLeaveDemo=model::leaveDemo)
                    }
                    SnackbarHost(snackbar,Modifier.align(Alignment.BottomCenter).padding(16.dp)) { data -> Snackbar(data,containerColor=Ink,contentColor=Parchment,shape=RoundedCornerShape(16.dp)) }
                }
            }
        }
        val selected=state.habits.firstOrNull { it.id==state.selectedId }
        if(selected!=null && sheet==null) {
            ModalBottomSheet(onDismissRequest={model.select(null)},sheetState=rememberModalBottomSheetState(skipPartiallyExpanded=true),containerColor=Parchment) {
                HabitDetail(selected,state.today,store.pro,state.wateringId==selected.id,onWater={model.water(selected)},onUndo={model.undo(selected)},
                    onEdit={editingId=selected.id;sheet="create"},onPro={sheet="shop"},onGrace={model.grace(selected)})
            }
        }
        if(sheet!=null) ModalBottomSheet(onDismissRequest={sheet=null;editingId=null},sheetState=rememberModalBottomSheetState(skipPartiallyExpanded=true),containerColor=Parchment) {
            when(sheet) {
                "create" -> HabitForm(state.habits.firstOrNull { it.id==editingId },store.ownedSeeds,
                    onSave={name,species,days,minute,reminders,variety ->
                        model.save(name,species,days,minute,reminders,state.habits.firstOrNull { it.id==editingId },variety);sheet=null;editingId=null
                    },onArchive={ habit -> model.archive(habit);sheet=null;editingId=null })
                "list" -> HabitList(state,onSelect={model.select(it);sheet=null},onWater=model::water,onAdd={editingId=null;sheet=if(state.active.size>=3&&!store.pro&&!state.demo) "shop" else "create"})
                "shop" -> GardenShop(store,onBuy={pkg -> (context as? Activity)?.let { model.store.purchase(it,pkg) } },onRestore=model.store::restore)
                "settings" -> GardenSettings(state,store.pro,light,onLight={lightOverride=it},onTheme={ if(it=="Natural"||store.pro) model.theme(it) else sheet="shop" },
                    onShop={sheet="shop"},onArchive={sheet=if(store.pro||state.demo) "archive" else "shop"},onPreview={model.demo();sheet=null},onWidgetHabit=model::widgetHabit)
                "archive" -> ArchiveScreen(state,onSelect={model.select(it);sheet=null})
            }
        }
        state.milestone?.let { milestone ->
            AlertDialog(onDismissRequest=model::dismissMilestone,containerColor=Parchment,
                icon={PlantArt(state.habits.firstOrNull { it.name==milestone.first }?.species ?: Species.SUNFLOWER,6,Modifier.size(180.dp),watering=true)},
                title={Text("${milestone.second} days of showing up",fontFamily=FontFamily.Serif,textAlign=TextAlign.Center)},
                text={Text("${milestone.first} is growing into something beautiful. Take a moment to enjoy it.",textAlign=TextAlign.Center)},
                confirmButton={TextButton(onClick={share(milestone);model.dismissMilestone()}) { Text("Share this moment") }},
                dismissButton={TextButton(onClick=model::dismissMilestone) { Text("Keep growing") }})
        }
    }
}

@Composable
private fun WelcomeScreen(onPlant:()->Unit,onPreview:()->Unit) {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(bottom=28.dp),horizontalAlignment=Alignment.CenterHorizontally) {
        Spacer(Modifier.height(18.dp))
        Brand()
        Spacer(Modifier.height(25.dp))
        Eyebrow("A GENTLER WAY TO GROW")
        Text("Small habits.\nBeautiful growth.",style=MaterialTheme.typography.displaySmall,textAlign=TextAlign.Center,modifier=Modifier.padding(top=10.dp))
        BoxWithConstraints(Modifier.fillMaxWidth()) {
            GardenArt(sampleGarden(LocalDate.now()),LocalDate.now(),GardenLight.MORNING,Modifier.fillMaxWidth().height(maxWidth*1.09f))
        }
        Text("Every habit is a seed.\nA little care each day brings it to life.",style=MaterialTheme.typography.bodyLarge,color=Quiet,textAlign=TextAlign.Center,modifier=Modifier.padding(horizontal=32.dp))
        Spacer(Modifier.height(26.dp))
        PrimaryButton("Let’s plant your first habit",Icons.Outlined.Spa,onPlant,Modifier.padding(horizontal=28.dp))
        TextButton(onClick=onPreview) { Text("Take a stroll through a sample garden",fontSize=12.sp,color=Quiet) }
    }
}

@Composable
fun Brand() {
    Row(verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(7.dp)) {
        Icon(Icons.Outlined.Spa,null,tint=Moss,modifier=Modifier.size(21.dp))
        Text("habitbotany",fontFamily=FontFamily.Serif,fontSize=23.sp,letterSpacing=(-.6).sp,color=Ink)
    }
}

@Composable
private fun GardenHome(state: GardenUiState,light:GardenLight,sharing:Boolean,onAdd:()->Unit,onSelect:(String)->Unit,onWater:(Habit)->Unit,onList:()->Unit,onShare:()->Unit,onSettings:()->Unit,onShop:()->Unit,onLeaveDemo:()->Unit) {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(bottom=22.dp)) {
        Row(Modifier.fillMaxWidth().padding(start=25.dp,end=16.dp,top=10.dp),verticalAlignment=Alignment.CenterVertically) {
            Box(Modifier.weight(1f)) { Brand() }
            RoundAction(Icons.Outlined.CameraAlt,"Share garden",onShare,enabled=!sharing)
            RoundAction(Icons.Outlined.Tune,"Garden settings",onSettings)
        }
        if(state.demo) {
            Row(Modifier.padding(horizontal=25.dp,vertical=8.dp).fillMaxWidth().clip(RoundedCornerShape(10.dp)).background(Color(0xFFE8EBDE)).padding(start=12.dp),verticalAlignment=Alignment.CenterVertically) {
                Text("SAMPLE GARDEN",letterSpacing=1.sp,fontSize=10.sp,color=Moss,modifier=Modifier.weight(1f))
                TextButton(onClick=onLeaveDemo) { Text("Start yours",fontSize=12.sp) }
            }
        }
        Row(Modifier.fillMaxWidth().padding(start=27.dp,end=27.dp,top=13.dp),verticalAlignment=Alignment.CenterVertically) {
            Eyebrow(state.today.format(DateTimeFormatter.ofPattern("EEEE, MMMM d")).uppercase())
            Spacer(Modifier.weight(1f))
            Icon(if(light==GardenLight.NIGHT) Icons.Outlined.DarkMode else Icons.Outlined.WbSunny,null,Modifier.size(15.dp),tint=Quiet)
        }
        Text("A little care,\na little growth.",style=MaterialTheme.typography.displaySmall,modifier=Modifier.padding(start=26.dp,top=10.dp))
        Row(Modifier.padding(start=28.dp,top=13.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(7.dp)) {
            Box(Modifier.size(6.dp).background(Color(0xFF809866),CircleShape))
            Text(if(state.active.isEmpty()) "Your next chapter starts with a seed." else if(state.completed==state.due.size) "All cared for. Enjoy your little sanctuary." else "Your garden is happy you’re here.",color=Quiet,fontSize=13.sp)
        }
        GardenInteractive(state,light,onSelect,onWater,onAdd,onList)
        Row(Modifier.fillMaxWidth().padding(horizontal=28.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.Center) {
            Icon(Icons.Outlined.WbTwilight,null,Modifier.size(16.dp),tint=Quiet)
            Text(light.label,fontSize=11.sp,color=Quiet,modifier=Modifier.padding(start=6.dp))
            Text("  ·  ",color=Quiet,fontSize=11.sp)
            Text("Tap a plant to check in",fontSize=11.sp,color=Quiet)
        }
        Spacer(Modifier.height(12.dp))
        TodayCard(state,onList,onAdd,onWater)
        Row(Modifier.fillMaxWidth().padding(start=28.dp,end=21.dp,top=17.dp),verticalAlignment=Alignment.CenterVertically) {
            Icon(Icons.Outlined.AutoAwesome,null,Modifier.size(17.dp),tint=Clay)
            Text("Good things take growing.",fontFamily=FontFamily.Serif,fontStyle=FontStyle.Italic,fontSize=14.sp,color=Quiet,modifier=Modifier.weight(1f).padding(start=8.dp))
            TextButton(onClick=onShop) { Text("Seed shop",fontSize=12.sp,color=Moss);Icon(Icons.Outlined.ArrowForward,null,Modifier.padding(start=5.dp).size(14.dp)) }
        }
    }
}

@Composable
private fun GardenInteractive(state:GardenUiState,light:GardenLight,onSelect:(String)->Unit,onWater:(Habit)->Unit,onAdd:()->Unit,onList:()->Unit) {
    val pages=(state.habits.size+5).div(6).coerceAtLeast(1)
    val pager=rememberPagerState(pageCount={pages})
    Column {
        HorizontalPager(pager,contentPadding=PaddingValues(horizontal=18.dp)) { page ->
            val habits=state.habits.drop(page*6).take(6)
            var zoom by remember { mutableFloatStateOf(1f) }
            val haptics=LocalHapticFeedback.current
            BoxWithConstraints(Modifier.fillMaxWidth().aspectRatio(1f/1.09f).clipToBounds().pointerInput(Unit) {
                detectTransformGestures { _, _, scale, _ -> zoom=(zoom*scale).coerceIn(1f,1.8f) }
            }) {
                val width=maxWidth
                Box(Modifier.fillMaxSize().graphicsLayer { scaleX=zoom;scaleY=zoom }) {
                    GardenArt(habits,state.today,light,Modifier.fillMaxSize(),state.wateringId,state.theme)
                    bedPositions.forEachIndexed { index,foot ->
                        val habit=habits.getOrNull(index)
                        val x=width*(foot.x/1000f-.16f)
                        val y=width*(foot.y/1000f-.22f)
                        Box(Modifier.offset(x,y).width(width*.32f).height(width*.32f)
                            .semantics { contentDescription=habit?.let { "${it.name}, ${it.species.title}, ${GrowthEngine.calculate(it,state.today).stageName}" } ?: "Plant a habit in empty bed ${index+1}" }
                            .combinedClickable(onClick={habit?.let { onSelect(it.id) } ?: onAdd()},onLongClick={habit?.let { haptics.performHapticFeedback(HapticFeedbackType.LongPress);onWater(it) }}),contentAlignment=Alignment.BottomCenter) {
                            if(habit!=null) {
                                Row(Modifier.clip(RoundedCornerShape(6.dp)).background(Parchment.copy(alpha=.92f)).padding(horizontal=7.dp,vertical=4.dp),verticalAlignment=Alignment.CenterVertically,horizontalArrangement=Arrangement.spacedBy(4.dp)) {
                                    Text(habit.species.title,fontSize=10.sp,lineHeight=12.sp,fontFamily=FontFamily.Serif,color=Moss,maxLines=1)
                                    if(habit.watered(state.today)) Icon(Icons.Outlined.Check,null,Modifier.size(10.dp),tint=Moss)
                                }
                            }
                        }
                    }
                    Box(Modifier.offset(width*.81f,width*.75f).size(48.dp).clickable(onClick=onList).semantics { contentDescription="Watering can: habits needing care" })
                }
                if(zoom>1.05f) TextButton(onClick={zoom=1f},modifier=Modifier.align(Alignment.TopEnd)) { Text("Reset zoom",fontSize=11.sp) }
            }
        }
        if(pages>1) Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.Center) {
            repeat(pages) { Box(Modifier.padding(4.dp).size(5.dp).background(if(pager.currentPage==it) Moss else Line,CircleShape)) }
        }
    }
}

@Composable
private fun TodayCard(state:GardenUiState,onList:()->Unit,onAdd:()->Unit,onWater:(Habit)->Unit) {
    Surface(Modifier.padding(horizontal=22.dp).fillMaxWidth().pointerInput(Unit) {
        var distance=0f
        detectVerticalDragGestures(onDragStart={distance=0f},onDragEnd={if(distance < -35f) onList()}) { _,amount -> distance+=amount }
    },shape=RoundedCornerShape(22.dp),color=Color(0xFFFDFCF6),border=BorderStroke(1.dp,Line)) {
        Column(Modifier.padding(19.dp)) {
            Row(verticalAlignment=Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("Today’s tending",fontFamily=FontFamily.Serif,fontSize=23.sp)
                    Text(if(state.active.isEmpty()) "A little beginning goes a long way." else "${state.completed} of ${state.due.size} habits watered",fontSize=12.sp,color=Quiet,modifier=Modifier.padding(top=4.dp))
                }
                Box(contentAlignment=Alignment.Center,modifier=Modifier.size(45.dp)) {
                    CircularProgressIndicator(progress={if(state.due.isEmpty()) 0f else state.completed.toFloat()/state.due.size},modifier=Modifier.size(43.dp),color=Moss,trackColor=Color(0xFFE8ECDF),strokeWidth=3.dp)
                    Icon(Icons.Outlined.WaterDrop,null,Modifier.size(18.dp),tint=Moss)
                }
            }
            Spacer(Modifier.height(16.dp))
            if(state.active.isEmpty()) PrimaryButton("Plant a habit",Icons.Outlined.Add,onAdd)
            else {
                val next=state.due.firstOrNull { !it.watered(state.today) }
                if(next!=null) Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(Color(0xFFF0F2E8)).padding(start=12.dp,end=4.dp,top=3.dp,bottom=3.dp),verticalAlignment=Alignment.CenterVertically) {
                    Icon(Icons.Outlined.Eco,null,Modifier.size(20.dp),tint=Moss)
                    Text(next.name,fontSize=13.sp,modifier=Modifier.weight(1f).padding(horizontal=10.dp),maxLines=2)
                    IconButton(onClick={onWater(next)}) { Icon(Icons.Outlined.WaterDrop,"Water ${next.name}",tint=Moss,modifier=Modifier.size(21.dp)) }
                }
                Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
                    TextButton(onClick=onList,contentPadding=PaddingValues(0.dp)) { Text("View your habits",fontSize=12.sp);Icon(Icons.Outlined.ArrowForward,null,Modifier.padding(start=7.dp).size(14.dp)) }
                    Spacer(Modifier.weight(1f))
                    TextButton(onClick=onAdd) { Icon(Icons.Outlined.Add,null,Modifier.size(16.dp));Text("Plant",fontSize=12.sp) }
                }
            }
        }
    }
}

@Composable
fun Eyebrow(text:String) { Text(text,fontSize=10.sp,lineHeight=15.sp,letterSpacing=1.7.sp,fontWeight=FontWeight.Medium,color=Quiet) }

@Composable
fun RoundAction(icon:ImageVector,label:String,onClick:()->Unit,enabled:Boolean=true) {
    IconButton(onClick=onClick,enabled=enabled) { Icon(icon,label,tint=Moss,modifier=Modifier.size(21.dp)) }
}

@Composable
fun PrimaryButton(text:String,icon:ImageVector?=null,onClick:()->Unit,modifier:Modifier=Modifier,enabled:Boolean=true) {
    Button(onClick=onClick,modifier=modifier.fillMaxWidth().heightIn(min=54.dp),enabled=enabled,shape=RoundedCornerShape(15.dp),colors=ButtonDefaults.buttonColors(containerColor=Moss,disabledContainerColor=Color(0xFFE3E7DA),disabledContentColor=Quiet)) {
        if(icon!=null) { Icon(icon,null,Modifier.size(18.dp));Spacer(Modifier.width(9.dp)) }
        Text(text,fontSize=14.sp)
    }
}
