package com.antigravity.hydro_reminder.hydro_reminder

import android.content.SharedPreferences
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * The app writes today's numbers together with their date. After midnight the
 * widgets would keep showing yesterday until the app is opened, so zero them here.
 */
object WidgetDayRollover {
    private val dayNames = listOf("Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pa") // Monday first

    fun apply(prefs: SharedPreferences) {
        val format = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val today = format.format(Date())
        val stored = prefs.getString("dataDate", null) ?: return
        if (stored == today) return

        val storedDate = try { format.parse(stored) } catch (_: Exception) { null } ?: return
        val daysPassed = ((format.parse(today)!!.time - storedDate.time + 43_200_000L) / 86_400_000L)
            .toInt().coerceIn(0, 5)

        val goal = prefs.getInt("baseGoal", prefs.getInt("dailyGoal", 2500))
        val oldStatuses = (prefs.getString("dayStatuses", null) ?: "0,0,0,0,0").split(",")
        val statuses = (oldStatuses.drop(daysPassed) + List(daysPassed) { "0" }).takeLast(5)
        val labels = (4 downTo 0).map { back ->
            val day = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -back) }
            dayNames[(day.get(Calendar.DAY_OF_WEEK) + 5) % 7]
        }

        prefs.edit()
            .putString("dataDate", today)
            .putInt("todayConsumed", 0)
            .putInt("percentage", 0)
            .putInt("dailyGoal", goal)
            .putInt("dailyRemaining", goal)
            .putString("dayStatuses", statuses.joinToString(","))
            .putString("dayLabels", labels.joinToString(","))
            // Blank values make each widget fall back to its "nothing yet" text
            .putString("mascotEmoji", "")
            .putString("mascotSubtitle", "")
            .putString("mascotTitle", "")
            .apply()
    }
}
