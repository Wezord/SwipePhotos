import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/apparence.dart';

/// La promesse « aucune photo ne quitte le téléphone » tient à ces réglages.
/// L'APK final se contrôle avec securite/verifier_apk.sh.
void main() {
  final manifeste = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('le lecteur de vidéos ne transmet pas de mesures à Android', () {
    expect(manifeste, contains('android:name=".SansMesures"'));
    final code = File(
      'android/app/src/main/kotlin/io/github/wezord/swipe_photos/SansMesures.kt',
    ).readAsStringSync();
    expect(code, contains('Context.MEDIA_METRICS_SERVICE) null'));
  });

  test('le même nom sous l’icône et dans l’application', () {
    expect(manifeste, contains('android:label="$nomApplication"'));
  });

  test(
    'seules les autorisations de lecture des photos et des vidéos sont demandées',
    () {
      final demandees = {
        for (final m in RegExp(
          r'<uses-permission\s[^>]*>',
        ).allMatches(manifeste))
          if (!m[0]!.contains('tools:node="remove"'))
            RegExp(r'android:name="([^"]+)"').firstMatch(m[0]!)![1],
      };
      expect(demandees, {
        'android.permission.READ_EXTERNAL_STORAGE',
        'android.permission.READ_MEDIA_IMAGES',
        'android.permission.READ_MEDIA_VIDEO',
        'android.permission.READ_MEDIA_VISUAL_USER_SELECTED',
      });
    },
  );

  test('l’accès à Internet est retiré, même demandé par une bibliothèque', () {
    expect(
      manifeste,
      contains(
        'android:name="android.permission.INTERNET" tools:node="remove"',
      ),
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
