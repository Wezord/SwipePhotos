import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/apparence.dart';

/// La promesse « aucune photo n'est transmise » tient à ces réglages. L'accès à
/// Internet sert seulement à l'annonce de l'écran de fin.
/// L'APK final se contrôle avec securite/verifier_apk.sh.
void main() {
  final manifeste = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('le lecteur de vidéos ne transmet pas de mesures à Android', () {
    expect(manifeste, contains('android:name=".SansMesures"'));
    final code = File(
      'android/app/src/main/kotlin/io/github/wezord/photolege/SansMesures.kt',
    ).readAsStringSync();
    expect(code, contains('Context.MEDIA_METRICS_SERVICE) null'));
  });

  test('le même nom sous l’icône et dans l’application', () {
    expect(manifeste, contains('android:label="$nomApplication"'));
  });

  test('seulement les photos, les vidéos et le réseau pour l’annonce', () {
    final demandees = {
      for (final m in RegExp(r'<uses-permission\s[^>]*>').allMatches(manifeste))
        if (!m[0]!.contains('tools:node="remove"'))
          RegExp(r'android:name="([^"]+)"').firstMatch(m[0]!)![1],
    };
    expect(demandees, {
      'android.permission.READ_EXTERNAL_STORAGE',
      'android.permission.READ_MEDIA_IMAGES',
      'android.permission.READ_MEDIA_VIDEO',
      'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
      'android.permission.INTERNET',
      'android.permission.ACCESS_NETWORK_STATE',
    });
  });

  test('l’identifiant publicitaire et le suivi d’Android sont retirés', () {
    for (final nom in [
      'com.google.android.gms.permission.AD_ID',
      'android.permission.ACCESS_ADSERVICES_AD_ID',
      'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
      'android.permission.ACCESS_ADSERVICES_TOPICS',
    ]) {
      expect(manifeste, contains('android:name="$nom" tools:node="remove"'));
    }
  });

  test('la publicité ne connaît ni la galerie ni le tri', () {
    Set<String> imports(String fichier) => {
      for (final m in RegExp(
        r"^import '([^']+)'",
        multiLine: true,
      ).allMatches(File(fichier).readAsStringSync()))
        m[1]!,
    };
    expect(imports('lib/publicite.dart'), {'package:flutter/widgets.dart'});
    expect(imports('lib/publicite_google.dart'), {
      'dart:async',
      'package:flutter/services.dart',
      'package:flutter/widgets.dart',
      'package:google_mobile_ads/google_mobile_ads.dart',
      'publicite.dart',
    });
    // Aucun autre fichier ne parle à la régie.
    final autres = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            !f.path.endsWith('publicite_google.dart') &&
            f.readAsStringSync().contains('google_mobile_ads'))
          f.path,
    ];
    expect(autres, isEmpty);
    // La demande ne porte que ce réglage : ni mot-clé, ni contenu.
    expect(
      File('lib/publicite_google.dart').readAsStringSync(),
      contains('request: const AdRequest(nonPersonalizedAds: true),'),
    );
  });

  test('la version publiée garde la base du kit d’annonces', () {
    expect(
      File('android/app/proguard-rules.pro').readAsStringSync(),
      contains('extends androidx.room.RoomDatabase { <init>(); }'),
    );
  });

  test('les choix ne partent pas dans la sauvegarde d’Android', () {
    expect(manifeste, contains('android:allowBackup="false"'));
    expect(
      manifeste,
      contains('android:dataExtractionRules="@xml/aucune_copie"'),
    );
  });
}
