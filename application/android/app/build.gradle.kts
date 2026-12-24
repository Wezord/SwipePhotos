import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Clé de publication, décrite dans android/key.properties. Ni ce fichier ni la clé
// ne vont dans le dépôt : voir securite/signature.md.
val fichierCle = rootProject.file("key.properties")
val cle = Properties().apply {
    if (fichierCle.exists()) fichierCle.inputStream().use { load(it) }
}

fun valeurCle(nom: String): String =
    requireNotNull(cle.getProperty(nom)) { "$nom manque dans key.properties" }

android {
    namespace = "io.github.wezord.swipe_photos"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // DÉFINITIF dès le premier envoi sur Google Play : ne plus jamais le changer.
        applicationId = "io.github.wezord.swipe_photos"
        minSdk = 30 // Première version avec la corbeille du système.
        targetSdk = 36 // Android 16, exigé par Google Play.
        // Le nombre après « + » dans pubspec.yaml, le même pour tous les fichiers :
        // voir gradle.properties. Il doit augmenter à chaque envoi.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (fichierCle.exists()) {
            create("publication") {
                storeFile = file(valeurCle("storeFile"))
                storePassword = valeurCle("storePassword")
                keyAlias = valeurCle("keyAlias")
                keyPassword = valeurCle("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sans key.properties, clé de test : pour des essais, jamais pour distribuer.
            signingConfig =
                signingConfigs.getByName(if (fichierCle.exists()) "publication" else "debug")
        }
    }
}

// Un App Bundle ne sert qu'à Google Play : jamais avec la clé de test.
gradle.taskGraph.whenReady {
    if (allTasks.none { it.project == project && it.name == "bundleRelease" }) return@whenReady
    val aide = "Voir securite/envoyer-sur-google-play.md."
    if (!fichierCle.exists()) {
        throw GradleException(
            "Pas de clé de publication : aucun fichier pour Google Play avec la clé de test. $aide",
        )
    }
    val declaree = file(valeurCle("storeFile"))
    if (!declaree.exists()) {
        throw GradleException("La clé indiquée dans key.properties est introuvable. $aide")
    }
    if (valeurCle("keyAlias") == "androiddebugkey" || declaree.name == "debug.keystore") {
        throw GradleException("key.properties désigne la clé de test. $aide")
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
