import 'package:material_ui/material_ui.dart';

import 'galerie.dart';
import 'langues/textes.dart';

/// Provisoire. Le même que `android:label` dans le manifeste, un test le vérifie.
const nomApplication = 'Photolège';

const rouge = Color(0xFFCF2318);
const bleu = Color(0xFF1B48C4);

/// Derrière une photo ou une vidéo en plein écran, dans les deux thèmes.
const fondPleinEcran = Color(0xFF0B0C0D);

/// « 90,0 Mo, durée 1:05 ». Certaines vidéos n'annoncent pas leur durée.
String titreVideo(Textes t, Photo video, int? octets) => [
  if (octets != null && octets > 0) t.poids(octets),
  switch (video.duree) {
    final d? when d > Duration.zero => t.dureeDe(duree(d)),
    _ => t.dureeInconnue,
  },
].join(', ');

/// « 1:05 », ou « 1:02:05 » au-delà d'une heure.
String duree(Duration d) {
  String deux(int n) => n.toString().padLeft(2, '0');
  final minutes = d.inMinutes % 60, secondes = deux(d.inSeconds % 60);
  return d.inHours > 0
      ? '${d.inHours}:${deux(minutes)}:$secondes'
      : '$minutes:$secondes';
}

/// Pour un mot qui commence une ligne.
String majuscule(String mot) => mot[0].toUpperCase() + mot.substring(1);

ThemeData theme(Brightness luminosite) {
  final sombre = luminosite == Brightness.dark;
  final fond = sombre ? const Color(0xFF161719) : Colors.white;
  final encre = sombre ? const Color(0xFFF3F3F1) : const Color(0xFF17181A);
  final doux = sombre ? const Color(0xFFA9ADB3) : const Color(0xFF595D63);
  final couleurs = ColorScheme.fromSeed(seedColor: bleu, brightness: luminosite)
      .copyWith(
        surface: fond,
        onSurface: encre,
        onSurfaceVariant: doux,
        surfaceContainerHighest: sombre
            ? const Color(0xFF232528)
            : const Color(0xFFF0F1F2),
        outlineVariant: sombre
            ? const Color(0xFF34373B)
            : const Color(0xFFDCDEE1),
      );
  final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  const texteBouton = TextStyle(fontSize: 17, fontWeight: FontWeight.w700);
  return ThemeData(
    colorScheme: couleurs,
    scaffoldBackgroundColor: fond,
    appBarTheme: AppBarTheme(backgroundColor: fond, scrolledUnderElevation: 0),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        height: 1.1,
        fontWeight: FontWeight.w800,
        color: encre, //
      ),
      titleMedium: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: encre,
      ),
      bodyMedium: TextStyle(fontSize: 16, height: 1.45, color: encre),
      bodySmall: TextStyle(fontSize: 14, height: 1.35, color: doux),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: encre,
        foregroundColor: fond,
        minimumSize: const Size.fromHeight(54),
        shape: forme,
        textStyle: texteBouton,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: encre,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

ButtonStyle boutonCouleur(Color couleur) => FilledButton.styleFrom(
  backgroundColor: couleur,
  foregroundColor: Colors.white,
);
