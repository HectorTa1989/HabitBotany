package com.habitbotany.app

import androidx.compose.animation.core.*
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.*
import androidx.compose.ui.graphics.drawscope.*
import androidx.compose.ui.unit.dp
import kotlin.math.*
import java.time.LocalDate
import java.time.LocalTime

val Parchment = Color(0xFFF7F5ED)
val Ink = Color(0xFF303D30)
val Moss = Color(0xFF49664B)
val Quiet = Color(0xFF7E8575)
val Line = Color(0xFFDFE2D5)
val Clay = Color(0xFFAF7955)

enum class GardenLight(val label: String, val sky: Color, val ground: Color) {
    MORNING("Morning light", Color(0xFFF6EDD8), Color(0xFFDCE3C4)),
    DAY("A little afternoon sun", Color(0xFFF2F1E4), Color(0xFFD9E1C5)),
    GOLDEN("Golden hour", Color(0xFFF3E5CF), Color(0xFFDBDBB7)),
    DUSK("Evening stillness", Color(0xFFE1DDE8), Color(0xFFB6C6BC)),
    NIGHT("Under the moonlight", Color(0xFF333F4A), Color(0xFF687D70));
    companion object {
        fun now() = when(LocalTime.now().hour) { in 6..9 -> MORNING; in 10..15 -> DAY; in 16..18 -> GOLDEN; in 19..21 -> DUSK; else -> NIGHT }
    }
}

val bedPositions = listOf(Offset(280f, 355f), Offset(710f, 395f), Offset(260f, 625f), Offset(720f, 680f), Offset(290f, 890f), Offset(730f, 932f))

@Composable
fun PlantArt(species: Species, stage: Int, modifier: Modifier = Modifier, wilt: Float = 0f, watering: Boolean = false, variety: String = "classic") {
    val transition = rememberInfiniteTransition(label = "plant breeze")
    val breeze by transition.animateFloat(-1f, 1f, infiniteRepeatable(tween(3200, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "sway")
    val growth by animateFloatAsState(stage.toFloat(), tween(3000), label = "unfurl")
    val rain by transition.animateFloat(0f, 1f, infiniteRepeatable(tween(1100, easing = LinearEasing)), label = "droplets")
    Canvas(modifier) {
        val unit = min(size.width / 300f, size.height / 390f)
        translate(size.width / 2, size.height * .88f) {
            scale(unit, unit, Offset.Zero) {
                drawOval(Color(0xFFC9C8AC).copy(alpha = .22f), Offset(-92f, -12f), Size(184f, 35f))
                drawPlant(species, growth, wilt, breeze, variety)
                if (watering) drawWater(rain)
            }
        }
    }
}

@Composable
fun GardenArt(habits: List<Habit>, today: LocalDate, light: GardenLight, modifier: Modifier = Modifier, wateringId: String? = null, theme: String = "Natural") {
    val transition = rememberInfiniteTransition(label = "living garden")
    val breeze by transition.animateFloat(-1f, 1f, infiniteRepeatable(tween(3500, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "breeze")
    val rain by transition.animateFloat(0f, 1f, infiniteRepeatable(tween(1200, easing = LinearEasing)), label = "water")
    val stages = habits.associate { habit -> key(habit.id) {
        val stage by animateFloatAsState(GrowthEngine.calculate(habit,today).stage.toFloat(), tween(3000), label = "new growth")
        habit.id to stage
    } }
    Canvas(modifier) { drawGarden(habits, today, light, breeze, rain, wateringId, theme, stages) }
}

fun DrawScope.drawGarden(habits: List<Habit>, today: LocalDate, light: GardenLight, breeze: Float = 0f, rain: Float = 0f, wateringId: String? = null, theme: String = "Natural", animatedStages: Map<String,Float> = emptyMap()) {
    val factor = min(size.width / 1000f, size.height / 1090f)
    withTransform({ translate((size.width - factor*1000f)/2f,0f); scale(factor, factor, Offset.Zero) }) {
        val ground = when(theme) { "Autumn" -> Color(0xFFDACEAF); "Winter" -> Color(0xFFDDE5DF); "Spring" -> Color(0xFFDCE5C9); else -> light.ground }
        // Watercolor-like washes and a softly irregular, raised garden perimeter.
        drawOval(light.sky.copy(alpha = .65f), Offset(-80f, 15f), Size(1160f, 1010f))
        drawOval(Color(0xFF899675).copy(alpha = .13f), Offset(53f, 195f), Size(910f, 845f))
        val island = Path().apply {
            moveTo(94f, 280f); cubicTo(180f, 163f, 410f, 141f, 532f, 181f)
            cubicTo(720f, 151f, 923f, 277f, 956f, 439f)
            cubicTo(1008f, 624f, 930f, 896f, 862f, 982f)
            cubicTo(656f, 1047f, 344f, 1023f, 152f, 942f)
            cubicTo(48f, 768f, 6f, 436f, 94f, 280f); close()
        }
        translate(0f, 19f) { drawPath(island, Color(0xFF8D9A76).copy(alpha = .45f)) }
        drawPath(island, ground)
        drawPath(island, Color.White.copy(alpha = .28f), style = Stroke(8f))
        // Winding gravel path.
        val path = Path().apply { moveTo(483f, 201f); cubicTo(533f, 440f, 419f, 623f, 495f, 1010f) }
        drawPath(path, Color(0xFFF0E9D7), style = Stroke(112f, cap = StrokeCap.Round))
        drawPath(path, Color(0xFFD8CCAF).copy(alpha = .5f), style = Stroke(1.5f))
        repeat(130) { i ->
            val x = 80f + ((i * 157 + 11) % 830)
            val y = 253f + ((i * 113 + 23) % 695)
            if (x in 445f..535f) drawCircle(Color(0xFFD6CBB3), 1.5f + i % 3, Offset(x, y))
            else if (i % 3 == 0) {
                drawLine(Color(0xFF9CAF85).copy(alpha = .4f), Offset(x, y), Offset(x + 3f, y - 9f), 2f)
                drawLine(Color(0xFF9CAF85).copy(alpha = .4f), Offset(x + 3f, y), Offset(x + 9f, y - 6f), 2f)
            }
        }
        // Rounded river stones at the garden's edge.
        listOf(Offset(91f, 548f), Offset(125f, 747f), Offset(913f, 576f), Offset(826f, 987f), Offset(386f, 1008f), Offset(700f, 200f)).forEachIndexed { i, p ->
            rotate((i * 31).toFloat(), p) {
                drawOval(Color(0xFF9EA28C), p, Size(32f, 21f))
                drawOval(Color(0xFFD1D0B8), p - Offset(0f, 4f), Size(32f, 21f))
            }
        }
        bedPositions.forEachIndexed { index, foot ->
            translate(foot.x, foot.y) {
                drawOval(Color(0xFF96A27C).copy(alpha = .4f), Offset(-162f, -32f), Size(324f, 140f))
                drawOval(Color(0xFFAD8A63), Offset(-148f, -35f), Size(296f, 115f))
                drawOval(Color(0xFFC9AA7E), Offset(-148f, -47f), Size(296f, 115f))
                drawOval(Color(0xFF826A4B), Offset(-134f, -38f), Size(268f, 91f))
                drawOval(Color(0xFF9D805B), Offset(-127f, -35f), Size(254f, 82f))
                repeat(25) { i ->
                    val x = -110f + ((i * 61 + index * 7) % 215)
                    val y = -18f + ((i * 17) % 51)
                    drawCircle(Color(0xFF6E5E43).copy(alpha = .25f), 1.7f + i % 2, Offset(x, y))
                }
                val habit = habits.getOrNull(index)
                if (habit != null) {
                    val growth = GrowthEngine.calculate(habit, today)
                    if (light == GardenLight.NIGHT && habit.watered(today)) drawCircle(Brush.radialGradient(listOf(Color(0xFFE4EBAD).copy(alpha = .26f), Color.Transparent), Offset(0f, -75f), 160f), 160f, Offset(0f, -75f))
                    drawPlant(habit.species, animatedStages[habit.id] ?: growth.stage.toFloat(), growth.wilt, breeze, habit.variety, light == GardenLight.NIGHT || light == GardenLight.DUSK)
                    if (habit.id == wateringId) drawWater(rain)
                } else {
                    drawLine(Color(0xFFE9D8B9).copy(alpha = .7f), Offset(-12f, 2f), Offset(12f, 2f), 3f, StrokeCap.Round)
                    drawLine(Color(0xFFE9D8B9).copy(alpha = .7f), Offset(0f, -10f), Offset(0f, 14f), 3f, StrokeCap.Round)
                }
            }
        }
        // Tiny botanical details make the empty garden feel cared for.
        translate(872f, 806f) {
            rotate(-18f) {
                drawRoundRect(Color(0xFF6E8E80), Offset(-23f, -17f), Size(51f, 46f), androidx.compose.ui.geometry.CornerRadius(9f))
                drawOval(Color(0xFF496B60), Offset(-17f, -23f), Size(38f, 17f))
                drawArc(Color(0xFF597B6E), -95f, 280f, false, Offset(10f, -14f), Size(36f, 38f), style = Stroke(6f))
                drawLine(Color(0xFF6E8E80), Offset(-15f, 9f), Offset(-52f, -19f), 12f, StrokeCap.Round)
                drawOval(Color(0xFF8FA99B), Offset(-66f, -31f), Size(24f, 15f))
            }
        }
        if (light == GardenLight.NIGHT) {
            drawCircle(Color(0xFFF3EDCA), 21f, Offset(830f, 85f))
            drawCircle(light.sky, 20f, Offset(842f, 77f))
            repeat(15) { i -> drawCircle(Color(0xFFF6EDCC).copy(alpha = .5f), 2f, Offset(100f + (i * 137) % 780, 30f + (i * 43) % 145)) }
        } else {
            // Hand-drawn flying insects.
            listOf(Offset(560f, 137f), Offset(160f, 200f), Offset(820f, 494f)).forEach { p ->
                drawOval(Color(0xFFD5AB52).copy(alpha = .8f), p + Offset(breeze * 4, 0f), Size(8f, 4f))
                drawOval(Color.White.copy(alpha = .75f), p + Offset(0f, -5f), Size(6f, 5f))
            }
        }
    }
}

private fun DrawScope.stem(from: Offset, to: Offset, color: Color, width: Float = 5f, bend: Float = 12f) {
    drawPath(Path().apply { moveTo(from.x, from.y); cubicTo(from.x + bend, from.y - (from.y - to.y) * .5f, to.x - bend, to.y + 35f, to.x, to.y) }, color, style = Stroke(width, cap = StrokeCap.Round))
}

private fun DrawScope.leaf(base: Offset, tip: Offset, breadth: Float, color: Color) {
    val dx = tip.x - base.x; val dy = tip.y - base.y
    val length = hypot(dx, dy).coerceAtLeast(1f)
    val normal = Offset(-dy / length * breadth, dx / length * breadth)
    val path = Path().apply {
        moveTo(base.x, base.y)
        cubicTo(base.x + dx * .25f + normal.x, base.y + dy * .25f + normal.y, tip.x + normal.x * .4f, tip.y + normal.y * .4f, tip.x, tip.y)
        cubicTo(tip.x - normal.x * .7f, tip.y - normal.y * .7f, base.x + dx * .3f - normal.x * .6f, base.y + dy * .3f - normal.y * .6f, base.x, base.y)
        close()
    }
    drawPath(path, color)
    drawPath(Path().apply { moveTo(base.x, base.y); quadraticTo(base.x + dx * .48f, base.y + dy * .52f, tip.x, tip.y) }, Color(0xFFDADEAE).copy(alpha = .42f), style = Stroke(1.2f))
}

fun DrawScope.drawPlant(species: Species, stage: Float, wilt: Float = 0f, breeze: Float = 0f, variety: String = "classic", night: Boolean = false) {
    val green = lerp(Color(0xFF567744), Color(0xFF9D8F6D), wilt * .7f)
    val lightGreen = lerp(Color(0xFF8DA361), Color(0xFFB0A083), wilt * .7f)
    val darkGreen = lerp(Color(0xFF365D3B), Color(0xFF756A50), wilt * .7f)
    val flower = when(variety) { "ghost_orchid", "ivory", "jasmine" -> Color(0xFFF8F5EC); "violet" -> Color(0xFFA58AB7); else -> lerp(Color(species.hex), Color(0xFFAD9981), wilt * .65f) }
    if (stage < .8f) {
        rotate(-28f, Offset.Zero) { drawOval(Color(0xFFDBC7A0), Offset(-10f, -15f), Size(20f, 30f)); drawLine(Color(0xFFA98C63), Offset(0f, -10f), Offset(0f, 9f), 1.4f) }
        return
    }
    val growth = (.36f + stage.coerceAtMost(6f) * .107f)
    val tilt = breeze * 1.2f + wilt * 11f
    rotate(tilt, Offset.Zero) {
        scale(growth, growth, Offset.Zero) {
            if (stage < 2f) {
                stem(Offset.Zero, Offset(0f, -75f), green, 5f)
                leaf(Offset(0f, -51f), Offset(-58f, -80f), 22f, green)
                leaf(Offset(0f, -64f), Offset(47f, -108f), 21f, lightGreen)
                return@scale
            }
            if (stage >= 7f) drawCircle(Brush.radialGradient(listOf(flower.copy(alpha = .15f), Color.Transparent), Offset(0f, -140f), 180f), 180f, Offset(0f, -140f))
            if(variety == "corpse_flower" && stage >= 5f) {
                repeat(5) { i -> leaf(Offset.Zero, Offset((i-2)*51f,-56f-(i%2)*35f),27f,green) }
                val spathe = Path().apply { moveTo(0f,-19f);cubicTo(-114f,-58f,-131f,-207f,-97f,-205f);cubicTo(-52f,-156f,78f,-165f,108f,-219f);cubicTo(136f,-156f,86f,-37f,0f,-19f);close() }
                drawPath(spathe,Color(0xFF8F4255))
                drawPath(spathe,Color(0xFFB78A6C),style=Stroke(4f))
                leaf(Offset(0f,-42f),Offset(6f,-308f),25f,Color(0xFFC3AA71))
                return@scale
            }
            if(variety == "jasmine") {
                repeat(7) { i ->
                    val p=Offset((i-3)*25f,-128f-(i*29)%87)
                    stem(Offset.Zero,p,green,3f)
                    leaf(Offset(p.x*.6f,p.y*.6f),p+Offset(30f,27f),14f,lightGreen)
                    if(stage>=5) repeat(5) { n -> rotate(n*72f,p) { leaf(p,p-Offset(0f,if(night) 32f else 13f),if(night) 10f else 5f,Color(0xFFF2EDD4)) } }
                }
                return@scale
            }
            if(variety == "eucalyptus") {
                val colors=listOf(Color(0xFFB38668),Color(0xFF92A372),Color(0xFFA891AF),Color(0xFFCEAC66))
                repeat(4) { i -> stem(Offset((i-2)*4f,0f),Offset((i-2)*3f,-240f),colors[i],4f,-3f) }
                repeat(15) { i ->
                    val p=Offset((if(i%2==0) -1 else 1)*(36f+i%4*13),-76f-i*13f)
                    stem(Offset(0f,p.y+23f),p,green,2f)
                    drawOval(Color(0xFF8CA89A),p-Offset(19f,10f),Size(38f,23f))
                    drawLine(Color(0xFFD0D9BD),p-Offset(12f,0f),p+Offset(12f,0f),1f)
                }
                return@scale
            }
            when(species) {
                Species.SUNFLOWER -> {
                    stem(Offset.Zero, Offset(2f, -239f), darkGreen, 9f, -8f)
                    listOf(Triple(-64f, -128f, -62f), Triple(70f, -175f, -110f), Triple(-79f, -211f, -151f), Triple(63f, -244f, -186f)).take(if (stage < 3) 2 else 4).forEach { (x,y,b) ->
                        stem(Offset(0f,b), Offset(x*.4f, y+13f), green, 3f)
                        leaf(Offset(x*.2f,b-6f), Offset(x,y + wilt*30f), 28f, if(x>0) lightGreen else green)
                    }
                    if (stage >= 5f) {
                        val center = Offset(2f, -242f)
                        val open = if(stage < 6) .6f else 1f
                        repeat(24) { i -> rotate(i * 15f, center) { leaf(center + Offset(0f,-12f), center + Offset((i%3-1)*3f,-82f*open), 17f, if(i%2==0) Color(0xFFE7B946) else Color(0xFFF1CE66)) } }
                        drawCircle(Color(0xFF6C4D2D), 32f*open, center)
                        drawCircle(Color(0xFF8D6A37), 26f*open, center)
                        repeat(65) { i -> val a=i*2.39996f; val r=sqrt(i.toFloat())*2.9f*open; drawCircle(if(i%2==0) Color(0xFFB5914F) else Color(0xFF503E28), 1.5f, center + Offset(cos(a)*r,sin(a)*r)) }
                    } else leaf(Offset(0f,-226f), Offset(8f,-265f), 19f, lightGreen)
                }
                Species.LOTUS -> {
                    drawOval(Color(0xFF89AE9F), Offset(-132f,-33f), Size(264f,85f))
                    drawOval(Color(0xFFAAC6B4), Offset(-116f,-27f), Size(232f,65f), style=Stroke(2f))
                    drawOval(Color(0xFFC9D8C2), Offset(-85f,-17f), Size(171f,43f), style=Stroke(1.5f))
                    listOf(Offset(-66f,-15f),Offset(52f,11f),Offset(47f,-26f)).forEachIndexed { i,p ->
                        drawArc(if(i%2==0) green else lightGreen, 30f, 305f, true, p-Offset(45f,18f), Size(90f,42f))
                        repeat(6) { n -> drawLine(Color(0xFFC2CF9D).copy(alpha=.45f),p,p+Offset(cos(n.toFloat())*39f,sin(n.toFloat())*16f),1f) }
                    }
                    stem(Offset(0f,0f),Offset(0f,-65f),green,4f)
                    val spread = if(stage>=6) 1f else if(stage>=5) .7f else .3f
                    repeat(3) { layer ->
                        for (i in -3..3) {
                            val angle = i * .32f
                            val tip = Offset(sin(angle) * (115f-layer*16f)*spread, -65f-cos(angle)*(89f-layer*12f))
                            leaf(Offset(0f,-42f), tip, 24f-layer*3f, lerp(flower, Color(0xFFF7E4DC), layer*.28f))
                        }
                    }
                    if(stage>=6) drawOval(Color(0xFFE5C878), Offset(-13f,-83f), Size(26f,13f))
                }
                Species.BAMBOO -> {
                    val count=if(stage>=4) 5 else 3
                    repeat(count) { i ->
                        val x=(i-count/2)*28f; val top=-205f-((i*47)%90)
                        stem(Offset(x,0f),Offset(x+8f,top),if(i%2==0) green else lightGreen,9f,3f)
                        var y=-30f
                        while(y>top+25f) {
                            drawLine(Color(0xFFD6D8A5),Offset(x-4f,y),Offset(x+7f,y-1f),3f)
                            val side=if((y.toInt()+i)%3==0) -1 else 1
                            val branch=Offset(x+side*42f,y-22f)
                            stem(Offset(x,y),branch,darkGreen,2f,0f)
                            leaf(branch, branch+Offset(side*45f,-25f),9f,green)
                            leaf(branch, branch+Offset(side*26f,30f),10f,lightGreen)
                            y-=47f
                        }
                    }
                }
                Species.LAVENDER -> {
                    repeat(19) { i ->
                        val x=(i-9)*10f; val top=-123f-((i*37)%92)
                        stem(Offset((i-9)*3f,0f),Offset(x,top),lightGreen,2.5f)
                        leaf(Offset(x*.5f,top*.4f),Offset(x-17f,top*.7f),7f,green)
                        leaf(Offset(x*.6f,top*.55f),Offset(x+17f,top*.8f),6f,lightGreen)
                        if(stage>=5) repeat(8) { j ->
                            drawOval(if(j%2==0) flower else lerp(flower,Color.White,.25f),Offset(x-6f+(j%2)*4,top+j*5f),Size(9f,9f))
                        }
                    }
                }
                Species.ORCHID -> {
                    repeat(5) { i -> leaf(Offset(0f,-3f),Offset((i-2)*44f,-38f-((i*19)%45)),23f,if(i%2==0) darkGreen else green) }
                    val orchidStem=Path().apply { moveTo(0f,0f); cubicTo(-32f,-175f,20f,-297f,96f,-216f) }
                    drawPath(orchidStem,darkGreen,style=Stroke(4f,cap=StrokeCap.Round))
                    if(stage>=5) repeat(if(stage>=7) 6 else 4) { i ->
                        val p=Offset(5f+i*25f,-219f+(i-1)*(i-1)*6f)
                        repeat(5) { j -> rotate(j*72f,p) { leaf(p,p+Offset(0f,-32f),21f,if(j%2==0) flower else lerp(flower,Color.White,.22f)) } }
                        drawCircle(Color(0xFFAA607F),7f,p); drawCircle(Color(0xFFF2D9A0),3f,p)
                    }
                }
                Species.CHERRY -> {
                    stem(Offset.Zero,Offset(0f,-243f),Color(0xFF826649),10f)
                    repeat(9) { i ->
                        val p=Offset((if(i%2==0) -1 else 1)*(40f+i*7f),-95f-i*16f)
                        stem(Offset(0f,-45f-i*18f),p,Color(0xFF826649),4f)
                        repeat(4) { j ->
                            val bud=p+Offset((j-2)*19f, -((j*17)%32).toFloat())
                            stem(p,bud,Color(0xFF826649),2f)
                            if(stage>=5) {
                                repeat(5) { n -> val a=n*1.256f; drawCircle(if(n%2==0) flower else lerp(flower,Color.White,.28f),9f,bud+Offset(cos(a)*9f,sin(a)*9f)) }
                                drawCircle(Color(0xFFC7888D),3f,bud)
                            } else leaf(p,bud-Offset(0f,15f),9f,lightGreen)
                        }
                    }
                }
                Species.MONEY_TREE -> {
                    repeat(3) { i ->
                        val path=Path().apply { moveTo((i-1)*9f,0f); cubicTo(25f,-55f,-29f,-96f,(i-1)*8f,-161f) }
                        drawPath(path, if(i%2==0) Color(0xFF937D53) else Color(0xFFB39A6B),style=Stroke(7f))
                    }
                    repeat(7) { i ->
                        val p=Offset((i-3)*28f,-165f-((i*29)%72))
                        stem(Offset(0f,-111f),p,green,3f)
                        repeat(5) { j -> val a=(j*1.22f-2.8f); leaf(p,p+Offset(cos(a)*46f,sin(a)*49f),14f,if(j%2==0) lightGreen else darkGreen) }
                    }
                }
                Species.SUCCULENT -> {
                    val mint=if(variety=="bioluminescent") Color(0xFF78C3BB) else Color(0xFF7C9E8D)
                    if(variety=="bioluminescent" && night) drawCircle(Brush.radialGradient(listOf(mint.copy(alpha=.48f),Color.Transparent),Offset(0f,-35f),160f),160f,Offset(0f,-35f))
                    repeat(3) { layer ->
                        repeat(9) { i ->
                            val a=i*.698f+layer*.3f
                            leaf(Offset(0f,-22f),Offset(cos(a)*(112f-layer*30f),-35f+sin(a)*(53f-layer*12f)-layer*17f),25f-layer*4f,lerp(mint,Color(0xFFD7DBC1),layer*.22f))
                        }
                    }
                    if(stage>=5) {
                        stem(Offset(0f,-35f),Offset(19f,-177f),green,4f)
                        repeat(5) { i -> drawCircle(Color(0xFFE1BA9C),8f,Offset(19f+(i%2)*12f,-177f+i*13f)) }
                    }
                }
            }
        }
    }
}

private fun DrawScope.drawWater(progress: Float) {
    repeat(17) { i ->
        val phase=(progress+i*.061f)%1f
        val x=-82f+(i*43)%165
        val y=-330f+phase*350f
        val alpha=sin(phase*PI).toFloat()*.85f
        drawLine(Color(0xFF9DCED4).copy(alpha=alpha),Offset(x,y),Offset(x-3f,y+12f),4f,StrokeCap.Round)
        if(i%4==0) drawCircle(Color.White.copy(alpha=alpha),2.5f,Offset(x+5f,y))
    }
}
