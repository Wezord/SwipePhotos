package io.github.wezord.swipe_photos

import android.app.Application
import android.content.Context

/**
 * Cache à toute l'application le service de mesures de lecture d'Android.
 *
 * Le lecteur de vidéos (Media3) lui transmet la durée, le format et les erreurs
 * de chaque lecture, et video_player n'a pas de réglage pour l'en empêcher. Il
 * accepte l'absence du service : il n'ouvre alors aucune session de mesure.
 */
class SansMesures : Application() {
    override fun getSystemService(name: String): Any? =
        if (name == Context.MEDIA_METRICS_SERVICE) null else super.getSystemService(name)
}
