package io.github.wezord.photolege

import android.content.ContentResolver
import android.content.Context
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import com.google.android.gms.ads.MobileAds
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

/**
 * Deux lectures de la galerie que photo_manager ne propose pas, et celle de l'accord
 * à la publicité. Lecture seule : rien ici ne
 * modifie ni ne supprime quoi que ce soit.
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messager = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messager, "photolege/accord").setMethodCallHandler { appel, reponse ->
            when (appel.method) {
                "lire" -> reponse.success(lireAccord())
                // Sinon le kit crée un identifiant propre à l'éditeur pour suivre le téléphone.
                "sansIdentifiantMaison" -> {
                    MobileAds.putPublisherFirstPartyIdEnabled(false)
                    reponse.success(null)
                }
                else -> reponse.notImplemented()
            }
        }
        // Hors du fil de l'écran : une grande galerie peut être lente à lire.
        val file = messager.makeBackgroundTaskQueue()
        MethodChannel(messager, "photolege/galerie", StandardMethodCodec.INSTANCE, file)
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

    /**
     * L'accord que la fenêtre de Google enregistre sur le téléphone, au format
     * européen TCF. Lecture seule : sert à ne demander aucune annonce après un refus.
     */
    private fun lireAccord(): Map<String, Any?> {
        val accord = getSharedPreferences("${packageName}_preferences", Context.MODE_PRIVATE)
        fun texte(cle: String) = accord.getString("IABTCF_$cle", null)
        return mapOf(
            "rgpd" to if (accord.contains("IABTCF_gdprApplies")) {
                accord.getInt("IABTCF_gdprApplies", 0)
            } else {
                null
            },
            "buts" to texte("PurposeConsents"),
            "interets" to texte("PurposeLegitimateInterests"),
            "partenaires" to texte("VendorConsents"),
            "partenairesInterets" to texte("VendorLegitimateInterests"),
        )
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
