import 'package:material_ui/material_ui.dart';

import 'galerie.dart';
import 'langues/textes.dart';
import 'symbole.dart';

/// Provisoire. Le même que `android:label` dans le manifeste, un test le vérifie.
const nomApplication = 'Photolège';

/// Brique : seulement pour ce qui supprime vraiment.
const rouge = Color(0xFFC2473D);

const bleu = Color(0xFF3E6E94);
const encreClaire = Color(0xFF17181A);

const police = 'Schibsted Grotesk';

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
  final encre = sombre ? const Color(0xFFF3F3F1) : encreClaire;
  final doux = sombre ? const Color(0xFFA9ADB3) : const Color(0xFF595D63);
  // Le bleu de l'icône ; de nuit, celui du ciel de sa photo.
  final accent = sombre ? const Color(0xFF9CC3DC) : const Color(0xFF24435C);
  final surAccent = sombre ? encreClaire : Colors.white;
  final neutre = sombre ? const Color(0xFF2A2C30) : const Color(0xFFEDEEEF);
  final couleurs = ColorScheme.fromSeed(seedColor: bleu, brightness: luminosite)
      .copyWith(
        // Sans cela, Material teinte tout d'un bleu dérivé.
        primary: accent,
        onPrimary: surAccent,
        secondaryContainer: neutre,
        onSecondaryContainer: encre,
        surfaceTint: Colors.transparent,
        surfaceContainerLow: fond,
        surfaceContainerHigh: fond,
        inverseSurface: encre,
        onInverseSurface: fond,
        surface: fond,
        onSurface: encre,
        onSurfaceVariant: doux,
        surfaceContainerHighest: neutre,
        outlineVariant: sombre
            ? const Color(0xFF34373B)
            : const Color(0xFFDCDEE1),
      );
  final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  const texteBouton = TextStyle(
    fontFamily: police,
    fontSize: 17,
    fontWeight: FontWeight.w700,
  );
  return ThemeData(
    fontFamily: police,
    colorScheme: couleurs,
    scaffoldBackgroundColor: fond,
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icone(Dessin.retour),
    ),
    appBarTheme: AppBarTheme(backgroundColor: fond, scrolledUnderElevation: 0),
    textTheme: TextTheme(
      headlineLarge: TextStyle(
        fontSize: 34,
        height: 1.05,
        letterSpacing: -.8,
        fontWeight: FontWeight.w800,
        color: encre, //
      ),
      titleMedium: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: encre,
      ),
      bodyMedium: TextStyle(fontSize: 16, height: 1.4, color: encre),
      bodySmall: TextStyle(fontSize: 14, height: 1.35, color: doux),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: surAccent,
        // Un bouton en attente porte un compteur : il doit rester lisible.
        disabledBackgroundColor: neutre,
        disabledForegroundColor: doux,
        minimumSize: const Size.fromHeight(54),
        shape: forme,
        textStyle: texteBouton,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: encre,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: police,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

/// Entoure ce qui est gardé dans une grille ; plus clair de nuit.
Color tourGardee(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF6F9FC4)
    : bleu;

ButtonStyle boutonCouleur(Color couleur) => FilledButton.styleFrom(
  backgroundColor: couleur,
  foregroundColor: Colors.white,
);
