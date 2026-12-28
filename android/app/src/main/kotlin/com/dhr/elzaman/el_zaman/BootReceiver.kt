package com.dhr.elzaman.el_zaman

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Mode kiosk cadangan: membuka el-Zaman setelah perangkat menyala.
 *
 * Bila el-Zaman sudah dijadikan aplikasi HOME, sistem membukanya sendiri dan
 * receiver ini tidak berpengaruh. Di Android 10+ start activity dari
 * background hanya diizinkan bila izin "tampil di atas aplikasi lain"
 * (SYSTEM_ALERT_WINDOW) sudah diberikan; tanpa izin itu panggilan diabaikan.
 * Hanya aktif di perangkat TV agar HP tidak ikut membuka aplikasi saat boot.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != "android.intent.action.QUICKBOOT_POWERON"
        ) return
        if (!MainActivity.isTv(context)) return

        val launch = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        try {
            context.startActivity(launch)
        } catch (_: Exception) {
            // Dibatasi sistem (izin belum diberikan) — abaikan.
        }
    }
}
