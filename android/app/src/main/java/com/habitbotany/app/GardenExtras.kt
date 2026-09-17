@file:OptIn(androidx.compose.foundation.layout.ExperimentalLayoutApi::class)
package com.habitbotany.app

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.*
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.*
import com.revenuecat.purchases.Package
import com.revenuecat.purchases.PackageType

@Composable
fun GardenShop(store:StoreState,onBuy:(Package)->Unit,onRestore:()->Unit) {
    var annual by remember { mutableStateOf(true) }
    val selection=store.packages.firstOrNull { it.packageType==if(annual) PackageType.ANNUAL else PackageType.MONTHLY }
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start=27.dp,end=27.dp,bottom=30.dp),horizontalAlignment=Alignment.CenterHorizontally) {
        Eyebrow("THE GARDEN CLUB")
        PlantArt(Species.ORCHID,7,Modifier.size(170.dp),variety="ghost_orchid")
        Text(if(store.pro) "Room to keep growing." else "A little more room\nto bloom.",style=MaterialTheme.typography.headlineMedium,textAlign=TextAlign.Center)
        Text("HabitBotany Pro",color=Quiet,fontSize=13.sp,modifier=Modifier.padding(top=9.dp,bottom=25.dp))
        listOf(Icons.Outlined.Spa to "As many habits as you can nurture",Icons.Outlined.History to "Your complete history, beautifully kept",Icons.Outlined.Palette to "A garden for every season",Icons.Outlined.CameraAlt to "Garden cards without the watermark").forEach { (icon,text) ->
            Row(Modifier.fillMaxWidth().padding(vertical=8.dp),verticalAlignment=Alignment.CenterVertically) {
                Icon(icon,null,Modifier.size(20.dp),tint=Moss)
                Text(text,fontSize=13.sp,modifier=Modifier.padding(start=13.dp))
            }
        }
        Spacer(Modifier.height(20.dp))
        if(!store.pro) {
            Row(Modifier.fillMaxWidth(),horizontalArrangement=Arrangement.spacedBy(10.dp)) {
                listOf(false,true).forEach { yearly ->
                    val pkg=store.packages.firstOrNull { it.packageType==if(yearly) PackageType.ANNUAL else PackageType.MONTHLY }
                    Column(Modifier.weight(1f).clip(RoundedCornerShape(16.dp)).background(if(annual==yearly) Color(0xFFE7ECDF) else Color.Transparent)
                        .border(if(annual==yearly) 1.5.dp else 1.dp,if(annual==yearly) Moss else Line,RoundedCornerShape(16.dp)).clickable {annual=yearly}.padding(16.dp)) {
                        Text(if(yearly) "Yearly" else "Monthly",fontSize=12.sp,color=Quiet)
                        Text(pkg?.product?.price?.formatted ?: if(yearly) "$34.99" else "$4.99",fontFamily=FontFamily.Serif,fontSize=26.sp,modifier=Modifier.padding(top=7.dp))
                        Text(if(yearly) "per year" else "per month",fontSize=11.sp,color=Quiet)
                    }
                }
            }
            Spacer(Modifier.height(17.dp))
            PrimaryButton(if(store.busy) "Connecting to the store…" else if(selection==null) "The garden club is opening soon" else "Grow with Pro",Icons.Outlined.AutoAwesome,
                {selection?.let(onBuy)},enabled=selection!=null&&!store.busy)
            Text(if(selection==null) "Preview pricing. No charge or subscription is started." else "${selection.product.price.formatted} ${if(annual) "per year" else "per month"}. Renews automatically until canceled in Google Play.",fontSize=10.sp,color=Quiet,textAlign=TextAlign.Center,modifier=Modifier.padding(top=12.dp))
        } else Text("Your Pro membership is active.",color=Moss)
        TextButton(onClick=onRestore,enabled=!store.busy) { Text("Restore purchases",fontSize=12.sp) }
        store.message?.let { Text(it,fontSize=12.sp,color=Clay,textAlign=TextAlign.Center,modifier=Modifier.padding(bottom=15.dp)) }
        HorizontalDivider(color=Line,modifier=Modifier.padding(vertical=19.dp))
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) { Eyebrow("SOMETHING A LITTLE RARE");Text("The seed collection",fontFamily=FontFamily.Serif,fontSize=23.sp,modifier=Modifier.padding(top=7.dp)) }
            Icon(Icons.Outlined.LocalFlorist,null,tint=Clay,modifier=Modifier.size(25.dp))
        }
        Text("Special plants. The same small, meaningful steps.",fontSize=12.sp,color=Quiet,modifier=Modifier.fillMaxWidth().padding(top=9.dp,bottom=14.dp))
        val seeds=listOf(Triple("jasmine","Night-blooming jasmine",Species.ORCHID),Triple("bioluminescent","Bioluminescent succulent",Species.SUCCULENT),Triple("eucalyptus","Rainbow eucalyptus",Species.MONEY_TREE),Triple("ghost_orchid","Ghost orchid",Species.ORCHID),Triple("corpse_flower","Corpse flower",Species.SUNFLOWER))
        seeds.forEach { (id,title,species) ->
            val pkg=store.seeds.firstOrNull { it.identifier==id }
            val owned=id in store.ownedSeeds
            Row(Modifier.fillMaxWidth().padding(vertical=5.dp).clip(RoundedCornerShape(16.dp)).background(Color(0xFFEEEEE4)).padding(12.dp),verticalAlignment=Alignment.CenterVertically) {
                PlantArt(species,6,Modifier.size(74.dp),variety=id)
                Column(Modifier.weight(1f).padding(start=10.dp)) {
                    Text(title,fontFamily=FontFamily.Serif,fontSize=17.sp)
                    Text(if(owned) "In your seed collection" else "One-time seed pack",fontSize=10.sp,color=Quiet,modifier=Modifier.padding(top=5.dp))
                }
                TextButton(onClick={pkg?.let(onBuy)},enabled=pkg!=null&&!owned&&!store.busy) { Text(if(owned) "Owned" else pkg?.product?.price?.formatted ?: "$1.99",fontSize=12.sp) }
            }
        }
    }
}

@Composable
fun GardenSettings(state:GardenUiState,pro:Boolean,light:GardenLight,onLight:(GardenLight?)->Unit,onTheme:(String)->Unit,onShop:()->Unit,onArchive:()->Unit,onPreview:()->Unit,onWidgetHabit:(String)->Unit) {
    var autoLight by remember { mutableStateOf(true) }
    Column(Modifier.fillMaxWidth().verticalScroll(rememberScrollState()).padding(start=26.dp,end=26.dp,bottom=30.dp)) {
        Eyebrow("MAKE YOURSELF AT HOME")
        Text("Your little sanctuary",style=MaterialTheme.typography.headlineMedium,modifier=Modifier.padding(top=8.dp,bottom=22.dp))
        Row(Modifier.fillMaxWidth(),verticalAlignment=Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) { Text("Follow the daylight",fontSize=15.sp);Text("Garden light follows your local clock.",fontSize=12.sp,color=Quiet) }
            Switch(autoLight,{autoLight=it;if(it) onLight(null) else onLight(light)})
        }
        if(!autoLight) FlowRow(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
            GardenLight.entries.forEach { item -> FilterChip(item==light,{onLight(item)},label={Text(item.name.lowercase().replaceFirstChar(Char::uppercase),fontSize=11.sp)}) }
        }
        HorizontalDivider(color=Line,modifier=Modifier.padding(vertical=20.dp))
        Eyebrow("GARDEN PALETTE")
        FlowRow(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
            listOf("Natural","Spring","Summer","Autumn","Winter").forEach { theme -> FilterChip(state.theme==theme,{onTheme(theme)},label={Text(theme,fontSize=12.sp)},trailingIcon={if(theme!="Natural"&&!pro) Icon(Icons.Outlined.Lock,null,Modifier.size(12.dp))}) }
        }
        HorizontalDivider(color=Line,modifier=Modifier.padding(vertical=20.dp))
        if(state.active.isNotEmpty()) {
            Eyebrow("HOME SCREEN PLANT")
            Text("Pick a plant for your small Android widget.",fontSize=12.sp,color=Quiet,modifier=Modifier.padding(top=8.dp))
            FlowRow(horizontalArrangement=Arrangement.spacedBy(8.dp)) {
                state.active.forEach { habit -> AssistChip(onClick={onWidgetHabit(habit.id)},label={Text(habit.name,fontSize=11.sp)}) }
            }
            HorizontalDivider(color=Line,modifier=Modifier.padding(vertical=20.dp))
        }
        SettingsRow("Garden memories","Plants from chapters past",Icons.Outlined.Inventory2,onArchive)
        SettingsRow("The garden club",if(pro) "Your Pro membership is active" else "More room, new seasons, rare seeds",Icons.Outlined.AutoAwesome,onShop)
        SettingsRow("Stroll through a sample garden","Explore without changing your habits",Icons.Outlined.Park,onPreview)
        HorizontalDivider(color=Line,modifier=Modifier.padding(vertical=20.dp))
        Text("Grown with intention.",fontFamily=FontFamily.Serif,fontSize=21.sp)
        Text("Your habits and history stay on this device. Reminder times are approximate and respect Android’s battery settings. Sounds are off.",fontSize=12.sp,color=Quiet,modifier=Modifier.padding(top=10.dp))
        Text("HabitBotany · Android 0.1",fontSize=10.sp,color=Quiet,modifier=Modifier.padding(top=21.dp))
    }
}

@Composable
private fun SettingsRow(title:String,subtitle:String,icon:androidx.compose.ui.graphics.vector.ImageVector,onClick:()->Unit) {
    Row(Modifier.fillMaxWidth().clickable(onClick=onClick).padding(vertical=14.dp),verticalAlignment=Alignment.CenterVertically) {
        Icon(icon,null,Modifier.size(22.dp),tint=Moss)
        Column(Modifier.weight(1f).padding(horizontal=14.dp)) { Text(title,fontSize=15.sp);Text(subtitle,fontSize=11.sp,color=Quiet,modifier=Modifier.padding(top=4.dp)) }
        Icon(Icons.Outlined.ChevronRight,null,Modifier.size(17.dp),tint=Quiet)
    }
}
