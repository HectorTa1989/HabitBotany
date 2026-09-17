package com.habitbotany.app

import android.content.Intent
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.*
import androidx.lifecycle.viewmodel.compose.viewModel

class MainActivity : ComponentActivity() {
    private var requestedHabit by mutableStateOf<String?>(null)
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        requestedHabit=intent.getStringExtra("habit_id")
        setContent {
            val model: GardenViewModel = viewModel()
            LaunchedEffect(requestedHabit) { requestedHabit?.let(model::select) }
            HabitBotanyApp(model)
        }
    }
    override fun onNewIntent(intent: Intent) { super.onNewIntent(intent); requestedHabit=intent.getStringExtra("habit_id") }
}
