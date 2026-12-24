package io.github.wezord.swipe_photos

import android.content.ContentResolver
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

/**
 * Deux lectures que photo_manager ne propose pas. Lecture seule : rien ici ne
 * modifie ni ne supprime quoi que ce soit.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messager = flutterEngine.dartExecutor.binaryMessenger
        // Hors du fil de l'écran : une grande galerie peut être lente à lire.
        val file = messager.makeBackgroundTaskQueue()
        MethodChannel(messager, "swipe_photos/galerie", StandardMethodCodec.INSTANCE, file)
            .setMethodCallHandler { appel, reponse ->
                val table = if (appel.arguments == "video") {
                    MediaStore.Video.Media.EXTERNAL_CONTENT_URI
                } else {
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI
                }
                try {
                    when (appel.method) {
                        "poids" -> reponse.success(
                            lire(table, MediaStore.MediaColumns.SIZE, MediaStore.MATCH_EXCLUDE),
                        )
                        "finsDeCorbeille" -> reponse.success(
                            lire(table, MediaStore.MediaColumns.DATE_EXPIRES, MediaStore.MATCH_ONLY),
                        )
                        else -> reponse.notImplemented()
                    }
                } catch (e: Exception) {
                    reponse.error("lecture", null, null)
                }
            }
    }

    /** Identifiant -> valeur de [colonne], sans les valeurs absentes. */
    private fun lire(table: Uri, colonne: String, corbeille: Int): Map<Long, Long> {
        val options = Bundle().apply {
            putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, corbeille)
        }
        val valeurs = HashMap<Long, Long>()
        val resolveur: ContentResolver = contentResolver
        resolveur.query(table, arrayOf(MediaStore.MediaColumns._ID, colonne), options, null)
            ?.use { lignes ->
                while (lignes.moveToNext()) {
                    if (!lignes.isNull(1)) valeurs[lignes.getLong(0)] = lignes.getLong(1)
                }
            }
        return valeurs
    }
}
