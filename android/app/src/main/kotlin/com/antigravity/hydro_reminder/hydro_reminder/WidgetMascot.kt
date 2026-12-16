package com.antigravity.hydro_reminder.hydro_reminder

import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import org.json.JSONObject
import java.util.Calendar

/**
 * Picks the mascot picture for the current time of day, so the widget keeps
 * changing while the app is closed. Keep the rules in step with
 * widgetRoutineKey in HydroWidgets.swift and MascotResolver in Dart.
 */
object WidgetMascot {
    fun routineKey(prefs: SharedPreferences): String {
        val now = Calendar.getInstance()
        val minutes = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        val percent = prefs.getInt("percentage", 0)
        val streak = prefs.getInt("streakDays", 0)

        val lastMillis = prefs.getString("lastLogAt", null)?.toLongOrNull()
        val lastToday = lastMillis?.takeIf {
            val last = Calendar.getInstance().apply { timeInMillis = it }
            last.get(Calendar.DAY_OF_YEAR) == now.get(Calendar.DAY_OF_YEAR) &&
                last.get(Calendar.YEAR) == now.get(Calendar.YEAR)
        }
        val sinceLast = lastToday?.let { (now.timeInMillis - it) / 60000 }

        if (minutes >= 21 * 60 + 30 || minutes < 6 * 60) return "bedtime"

        val slump = minutes in (14 * 60)..(16 * 60 + 30)
        val daytime = minutes in (9 * 60)..(21 * 60 + 59)

        if (percent >= 100) {
            return when {
                sinceLast != null && sinceLast < 45 -> "goal_reached"
                sinceLast != null && daytime && sinceLast >= 210 -> "thirsty"
                slump -> "afternoon_slump"
                minutes in (17 * 60) until (19 * 60 + 30) -> "workout"
                minutes >= 19 * 60 + 30 -> "evening"
                streak >= 3 -> "streak_fire"
                else -> "goal_reached"
            }
        }

        // Nothing drunk by the afternoon: nag
        if (percent <= 0 && minutes >= 14 * 60) return "thirsty"
        if (sinceLast != null && daytime && sinceLast >= 210 && percent < 70) return "thirsty"
        if (slump && percent < 50) return "afternoon_slump"
        if (streak >= 3 && percent >= 75) return "streak_fire"

        return when {
            minutes <= 9 * 60 + 30 -> "morning"
            minutes <= 11 * 60 + 30 -> if (percent < 25) "morning" else "work_focus"
            minutes < 14 * 60 -> "lunch"
            minutes <= 16 * 60 + 30 -> "afternoon_slump"
            minutes <= 19 * 60 + 30 -> "workout"
            else -> "evening"
        }
    }

    /** Title and message the app prepared for this state, in its language. */
    fun text(prefs: SharedPreferences, key: String): Pair<String, String>? {
        val raw = prefs.getString("routineTexts", null) ?: return null
        return try {
            val entry = JSONObject(raw).getJSONArray(key)
            Pair(entry.getString(0), entry.getString(1))
        } catch (_: Exception) {
            null
        }
    }

    /** The bundled Flutter asset, scaled down to widget size. */
    fun bitmap(context: Context, mascotType: String, key: String): Bitmap? {
        val path = "flutter_assets/assets/mascots/${mascotType}_$key.png"
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            context.assets.open(path).use { BitmapFactory.decodeStream(it, null, bounds) }
            var sample = 1
            while (maxOf(bounds.outWidth, bounds.outHeight) / sample > 512) sample *= 2
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            val decoded = context.assets.open(path).use { BitmapFactory.decodeStream(it, null, options) }
                ?: return null
            // Same 320 px the app used to push; RemoteViews has a tight memory budget
            val scale = 320f / maxOf(decoded.width, decoded.height)
            if (scale >= 1f) decoded else Bitmap.createScaledBitmap(
                decoded, (decoded.width * scale).toInt(), (decoded.height * scale).toInt(), true)
        } catch (_: Exception) {
            null
        }
    }
}
