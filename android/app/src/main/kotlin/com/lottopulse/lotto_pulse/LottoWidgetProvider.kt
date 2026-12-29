package com.lottopulse.lotto_pulse

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class LottoWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = buildRemoteViews(context, widgetData)
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun buildRemoteViews(
        context: Context,
        widgetData: SharedPreferences,
    ): RemoteViews {
        val gameId = readString(widgetData, KEY_GAME_ID, DEFAULT_GAME_ID)
            .ifBlank { DEFAULT_GAME_ID }
        val gameName = readString(widgetData, KEY_GAME_NAME, DEFAULT_GAME_NAME)
            .ifBlank { DEFAULT_GAME_NAME }
        val region = readString(widgetData, KEY_REGION, DEFAULT_REGION)
        val accentHex = readString(widgetData, KEY_ACCENT_COLOR, DEFAULT_ACCENT_COLOR)
        val jackpot = readString(widgetData, KEY_JACKPOT, DEFAULT_JACKPOT)
        val drawDate = readString(widgetData, KEY_DRAW_DATE, DEFAULT_DRAW_DATE)
        val nextDraw = readString(widgetData, KEY_NEXT_DRAW, DEFAULT_NEXT_DRAW)
        val numbersCsv = readString(widgetData, KEY_NUMBERS, DEFAULT_NUMBERS)
        val bonusNumbersCsv = readString(widgetData, KEY_BONUS_NUMBERS, DEFAULT_BONUS_NUMBERS)
        val bonusLabel = readString(widgetData, KEY_BONUS_LABEL, DEFAULT_BONUS_LABEL)
        val lastUpdated = readString(widgetData, KEY_LAST_UPDATED, DEFAULT_LAST_UPDATED)
        val ticketMatches = readString(widgetData, KEY_TICKET_MATCHES, DEFAULT_TICKET_MATCHES)
        val hasWin = readBoolean(widgetData, KEY_HAS_WIN, false)

        val mainNumbers = parseCsvTokens(numbersCsv)
        val bonusNumbers = parseCsvTokens(bonusNumbersCsv)

        val views = RemoteViews(context.packageName, R.layout.lotto_widget_layout)

        // Accent dot tinting
        val accentColor = parseColorSafely(accentHex, DEFAULT_ACCENT_COLOR)
        views.setInt(R.id.accent_dot, "setColorFilter", accentColor)

        // Header fields
        views.setTextViewText(R.id.game_name, gameName)
        if (region.isNotBlank()) {
            views.setTextViewText(R.id.region_badge, region)
            views.setViewVisibility(R.id.region_badge, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.region_badge, View.GONE)
        }
        views.setTextViewText(R.id.jackpot_text, jackpot)

        // Main lottery balls (up to 6)
        MAIN_BALL_IDS.forEachIndexed { index, viewId ->
            val value = mainNumbers.getOrNull(index)
            if (!value.isNullOrBlank()) {
                views.setTextViewText(viewId, value)
                views.setViewVisibility(viewId, View.VISIBLE)
            } else {
                views.setViewVisibility(viewId, View.GONE)
            }
        }

        // Bonus divider, label, and bonus balls (up to 2)
        val hasBonus = bonusNumbers.isNotEmpty()
        views.setViewVisibility(
            R.id.bonus_divider,
            if (hasBonus && mainNumbers.isNotEmpty()) View.VISIBLE else View.GONE,
        )
        if (hasBonus && bonusLabel.isNotBlank()) {
            views.setTextViewText(R.id.bonus_label, bonusLabel)
            views.setViewVisibility(R.id.bonus_label, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.bonus_label, View.GONE)
        }
        BONUS_BALL_IDS.forEachIndexed { index, viewId ->
            val value = bonusNumbers.getOrNull(index)
            if (!value.isNullOrBlank()) {
                views.setTextViewText(viewId, value)
                views.setViewVisibility(viewId, View.VISIBLE)
            } else {
                views.setViewVisibility(viewId, View.GONE)
            }
        }

        // Bottom metadata
        val drawMeta = when {
            drawDate.isNotBlank() && nextDraw.isNotBlank() -> "$drawDate · Next: $nextDraw"
            drawDate.isNotBlank() -> drawDate
            nextDraw.isNotBlank() -> "Next: $nextDraw"
            else -> ""
        }
        if (drawMeta.isNotBlank()) {
            views.setTextViewText(R.id.draw_meta, drawMeta)
            views.setViewVisibility(R.id.draw_meta, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.draw_meta, View.GONE)
        }

        if (lastUpdated.isNotBlank()) {
            views.setTextViewText(R.id.last_updated, lastUpdated)
            views.setViewVisibility(R.id.last_updated, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.last_updated, View.GONE)
        }

        // Ticket match badge styling
        val badgeText = ticketMatches.ifBlank { DEFAULT_TICKET_MATCHES }
        views.setTextViewText(R.id.ticket_match_badge, badgeText)
        if (hasWin) {
            views.setInt(
                R.id.ticket_match_badge,
                "setBackgroundResource",
                R.drawable.widget_win_badge_bg,
            )
            views.setTextColor(R.id.ticket_match_badge, WIN_BADGE_TEXT_COLOR)
        } else {
            views.setInt(
                R.id.ticket_match_badge,
                "setBackgroundResource",
                R.drawable.widget_badge_bg,
            )
            views.setTextColor(R.id.ticket_match_badge, DEFAULT_BADGE_TEXT_COLOR)
        }

        // Launch game detail on card tap
        val openGameUri = Uri.parse("$OPEN_GAME_URI_PREFIX${Uri.encode(gameId)}")
        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            openGameUri,
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent)

        // Trigger background sync on refresh button tap
        val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse(REFRESH_URI),
        )
        views.setOnClickPendingIntent(R.id.btn_refresh, refreshIntent)

        return views
    }

    private fun readString(
        prefs: SharedPreferences,
        key: String,
        defaultValue: String,
    ): String {
        return try {
            prefs.getString(key, defaultValue) ?: defaultValue
        } catch (_: ClassCastException) {
            defaultValue
        }
    }

    private fun readBoolean(
        prefs: SharedPreferences,
        key: String,
        defaultValue: Boolean,
    ): Boolean {
        return try {
            prefs.getBoolean(key, defaultValue)
        } catch (_: ClassCastException) {
            defaultValue
        }
    }

    private fun parseCsvTokens(raw: String): List<String> {
        return raw.split(',')
            .map { it.trim() }
            .filter { it.isNotEmpty() }
    }

    private fun parseColorSafely(hex: String, fallbackHex: String): Int {
        val candidate = hex.trim()
        if (candidate.isNotEmpty()) {
            try {
                return Color.parseColor(candidate)
            } catch (_: IllegalArgumentException) {
                // Fall back to default accent color below.
            }
        }
        return Color.parseColor(fallbackHex)
    }

    companion object {
        // Must match lib/src/core/widget_keys.dart character-for-character.
        const val KEY_GAME_ID = "widget_game_id"
        const val KEY_GAME_NAME = "widget_game_name"
        const val KEY_REGION = "widget_region"
        const val KEY_ACCENT_COLOR = "widget_accent_color"
        const val KEY_JACKPOT = "widget_jackpot"
        const val KEY_DRAW_DATE = "widget_draw_date"
        const val KEY_NEXT_DRAW = "widget_next_draw"
        const val KEY_NUMBERS = "widget_numbers"
        const val KEY_BONUS_NUMBERS = "widget_bonus_numbers"
        const val KEY_BONUS_LABEL = "widget_bonus_label"
        const val KEY_LAST_UPDATED = "widget_last_updated"
        const val KEY_TICKET_MATCHES = "widget_ticket_matches"
        const val KEY_HAS_WIN = "widget_has_win"

        const val REFRESH_URI = "lottopulse://widget/refresh"
        const val OPEN_GAME_URI_PREFIX = "lottopulse://app/game/"

        private const val DEFAULT_GAME_ID = "powerball"
        private const val DEFAULT_GAME_NAME = "Powerball"
        private const val DEFAULT_REGION = "US"
        private const val DEFAULT_ACCENT_COLOR = "#E53935"
        private const val DEFAULT_JACKPOT = "\$412M"
        private const val DEFAULT_DRAW_DATE = "Mon, Dec 21"
        private const val DEFAULT_NEXT_DRAW = "Wed, Dec 23 · 10:59 PM"
        private const val DEFAULT_NUMBERS = "07,14,23,41,62"
        private const val DEFAULT_BONUS_NUMBERS = "18"
        private const val DEFAULT_BONUS_LABEL = "PB"
        private const val DEFAULT_LAST_UPDATED = "Tap refresh to sync"
        private const val DEFAULT_TICKET_MATCHES = "No active tickets"

        private val WIN_BADGE_TEXT_COLOR = Color.parseColor("#34D399")
        private val DEFAULT_BADGE_TEXT_COLOR = Color.parseColor("#CBD5E1")

        private val MAIN_BALL_IDS = intArrayOf(
            R.id.ball_1,
            R.id.ball_2,
            R.id.ball_3,
            R.id.ball_4,
            R.id.ball_5,
            R.id.ball_6,
        )

        private val BONUS_BALL_IDS = intArrayOf(
            R.id.bonus_ball_1,
            R.id.bonus_ball_2,
        )
    }
}
