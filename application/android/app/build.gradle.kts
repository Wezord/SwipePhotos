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
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "io.github.wezord.swipe_photos"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 30 // Première version avec la corbeille du système.
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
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

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
