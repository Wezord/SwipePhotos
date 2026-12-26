package io.github.wezord.photolege

import android.app.Activity
import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

/**
 * Ce que photo_manager ne propose pas : deux lectures, et le déplacement hors du
 * fil de l'écran, qu'il figerait plusieurs secondes. Rien ici ne supprime ni ne
 * modifie une image.
 */
class MainActivity : FlutterActivity() {
    private var accord: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messager = flutterEngine.dartExecutor.binaryMessenger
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
                        "demanderDeplacement" -> {
                            val images = images(appel.argument("ids")!!)
                            runOnUiThread { demander(images, reponse) }
                        }
                        "deplacer" -> {
                            val dossier = appel.argument<String>("dossier")!!
                            deplacer(images(appel.argument("ids")!!), dossier)
                            reponse.success(null)
                        }
                        else -> reponse.notImplemented()
                    }
                } catch (e: Exception) {
                    reponse.error("lecture", null, null)
                }
            }
    }

    private fun images(ids: List<String>): List<Uri> = ids.map {
        ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, it.toLong())
    }

    /** La fenêtre d'Android, une seule fois pour toutes les photos. */
    private fun demander(images: List<Uri>, reponse: MethodChannel.Result) {
        if (accord != null) return reponse.error("occupe", null, null)
        accord = reponse
        try {
            val demande = MediaStore.createWriteRequest(contentResolver, images)
            startIntentSenderForResult(demande.intentSender, DEMANDE, null, 0, 0, 0)
        } catch (e: Exception) {
            accord = null
            reponse.error("demande", null, null)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != DEMANDE) return super.onActivityResult(requestCode, resultCode, data)
        accord?.success(resultCode == Activity.RESULT_OK)
        accord = null
    }

    /**
     * Android refuse les photos pour lesquelles la personne n'a pas donné son
     * accord. L'application relit ensuite où est chacune.
     */
    private fun deplacer(images: List<Uri>, dossier: String) {
        val valeurs = ContentValues().apply {
            put(MediaStore.MediaColumns.RELATIVE_PATH, dossier)
        }
        for (image in images) {
            try {
                contentResolver.update(image, valeurs, null, null)
            } catch (e: Exception) {
                // Celle-ci reste où elle est, les autres continuent.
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

    private companion object {
        const val DEMANDE = 7301
    }
}
