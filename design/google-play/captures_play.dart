// Captures de la fiche Google Play : les vrais écrans, avec des photos d'exemple.
// À copier dans application/test/, puis lancer depuis application/, un essai à
// la fois si besoin. Demande l'application 0.3.12 ou plus récente. LANGUE vaut
// « fr » par défaut ; toute langue de l'application convient. IMAGES dit où lire les photos, SORTIE où écrire :
//   IMAGES=../design/maquette/img SORTIE=../design/google-play/ecrans \
//     FLUTTER_ROOT=<flutter> flutter test test/captures_play.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/apparence.dart' hide police;
import 'package:swipe_photos/apprentissage.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/conseils.dart';
import 'package:swipe_photos/ecrans/habitudes.dart';
import 'package:swipe_photos/ecrans/ranger.dart';
import 'package:swipe_photos/ecrans/relecture.dart';
import 'package:swipe_photos/ecrans/tri.dart';
import 'package:swipe_photos/ecrans/videos.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/gouts.dart';
import 'package:swipe_photos/langue.dart';
import 'package:swipe_photos/langues/textes.dart';
import 'package:swipe_photos/rangement.dart';
import 'package:swipe_photos/semblables.dart';
import 'package:swipe_photos/tri.dart';
import 'package:swipe_photos/videos.dart';

import 'tri_test.dart' show FausseGalerie, FausseMemoire, range;

final dossier = Platform.environment['IMAGES']!;
final sortie = Platform.environment['SORTIE']!;
final langue = Langue();
final textes = ChargeurTextes.pour(
  Locale(Platform.environment['LANGUE'] ?? 'fr'),
);

/// Taille de l'écran dans l'image finale : 920 x 1560 pixels.
const taille = Size(412, 698.6), echelle = 920 / 412;

Uint8List lire(String nom) => File('$dossier/$nom.jpg').readAsBytesSync();

class GalerieExemple extends FausseGalerie {
  GalerieExemple(super.contenu, [super.media]);

  /// « capture3:c-meteo » montre l'image c-meteo.jpg.
  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) async =>
      lire(photo.id.split(':').last);

  /// Les modèles d'image ne tournent pas ici : un vecteur propre à chaque
  /// image, sans visage. Aucune capture ne montre leur résultat.
  @override
  Future<Regard> regard(Photo photo) async {
    final r = Random(photo.id.split(':').last.hashCode);
    return Regard(
      Int8List.fromList([
        for (var i = 0; i < Regard.taille; i++) r.nextInt(32) - 16,
      ]),
      visage: false,
    );
  }

  /// Le même calcul que sur le téléphone.
  @override
  Future<Signature> signature(Photo photo) async {
    final codec = await ui.instantiateImageCodec(
      lire(photo.id.split(':').last),
      targetWidth: 340,
    );
    final image = (await codec.getNextFrame()).image;
    final rgba = await image.toByteData();
    return Signature.depuisRgba(
      image.width,
      image.height,
      rgba!.buffer.asUint8List(),
    );
  }
}

Photo exemple(
  String id,
  DateTime date, {
  TypePhoto type = TypePhoto.autre,
  int? secondes,
}) {
  final octets = lire(id.split(':').last);
  final (l, h) = _dimensions(octets);
  return Photo(
    id: id,
    date: date,
    largeur: l * 4,
    hauteur: h * 4,
    type: type,
    duree: secondes == null ? null : Duration(seconds: secondes),
  );
}

(int, int) _dimensions(Uint8List o) {
  var i = 2;
  while (true) {
    final m = o[i + 1];
    if (m >= 0xC0 && m <= 0xC2) {
      return (o[i + 7] * 256 + o[i + 8], o[i + 5] * 256 + o[i + 6]);
    }
    i += 2 + o[i + 2] * 256 + o[i + 3];
  }
}

final cle = GlobalKey();

Future<void> attendre(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 400));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
  }
  await t.pump(const Duration(milliseconds: 400));
}

ThemeData _themeTelephone() =>
    theme(Brightness.light).copyWith(platform: TargetPlatform.android);

/// [retour] : ouvert par-dessus un autre écran, donc avec sa flèche.
Future<void> montrer(
  WidgetTester t,
  Tri tri,
  Widget ecran, {
  bool retour = false,
}) async {
  t.view
    ..devicePixelRatio = echelle
    ..physicalSize = taille * echelle;
  addTearDown(t.view.reset);
  Tri vide(Media m) => Tri(FausseGalerie([], m), FausseMemoire());
  final videos = tri.media == Media.video
      ? Videos(vide(Media.photo), tri)
      : Videos(tri, vide(Media.video));
  await t.pumpWidget(
    RepaintBoundary(
      key: cle,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: langue.locale,
        supportedLocales: [for (final l in langues) Locale(l.code)],
        localizationsDelegates: const [
          ChargeurTextes(),
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: _themeTelephone(),
        // Les conseils du début ne s'affichent qu'une fois : déjà vus ici.
        builder: (_, page) => AccesLangue(
          langue,
          child: AccesVideos(
            videos,
            child: AccesConseils(Conseils.vus(), child: page!),
          ),
        ),
        home: ListenableBuilder(
          listenable: tri,
          builder: (_, _) => retour ? const Scaffold() : ecran,
        ),
      ),
    ),
  );
  if (retour) {
    t
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => ecran))
        .ignore();
  }
  await attendre(t);
}

Future<void> enregistrer(WidgetTester t, String nom) async {
  final rendu =
      cle.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await rendu.toImage(pixelRatio: echelle);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$sortie/$nom.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> police(String famille, List<String> fichiers) async {
  final racine = Platform.environment['FLUTTER_ROOT']!;
  final chargeur = FontLoader(famille);
  for (final f in fichiers) {
    final o = File(
      '$racine/bin/cache/artifacts/material_fonts/$f',
    ).readAsBytesSync();
    chargeur.addFont(Future.value(ByteData.sublistView(o)));
  }
  await chargeur.load();
}

void main() {
  final aujourdhui = DateTime(2026, 9, 20);
  Tri nouveau(FausseGalerie g, [int graine = 1]) => Tri(
    g,
    FausseMemoire(),
    hasard: Random(graine),
    horloge: () => aujourdhui,
  );

  /// Créé hors de l'horloge des tests, sinon son démarrage n'aboutit pas. Une
  /// seconde pour comparer les photos semblables.
  Future<Tri> demarre(WidgetTester t, FausseGalerie g) async =>
      (await t.runAsync(() async {
        final tri = nouveau(g);
        await tri.demarrer();
        await Future<void>.delayed(const Duration(seconds: 1));
        return tri;
      }))!;

  setUpAll(() async {
    await langue.choisir(textes.code);
    await police('Roboto', [
      for (final g in ['Regular', 'Medium', 'Bold', 'Black']) 'Roboto-$g.ttf',
    ]);
    final schibsted = FontLoader('Schibsted Grotesk');
    for (final g in ['Regular', 'Bold', 'ExtraBold']) {
      final o = File('polices/SchibstedGrotesk-$g.ttf').readAsBytesSync();
      schibsted.addFont(Future.value(ByteData.sublistView(o)));
    }
    await schibsted.load();
    await police('MaterialIcons', ['MaterialIcons-Regular.otf']);
  });

  // Les tests remplacent les ombres par des aplats noirs.
  Future<void> avecOmbres(Future<void> Function() f) async {
    debugDisableShadows = false;
    try {
      await f();
    } finally {
      debugDisableShadows = true;
    }
  }

  /// Dix captures triées, neuf écartées, puis un oui à la question.
  Future<Tri> habitude(int graine) async {
    const images = ['c-score', 'c-carte', 'c-recette', 'c-chat', 'c-code'];
    final g =
        GalerieExemple([
            for (var i = 0; i < 10; i++)
              exemple(
                'capture$i:${images[i % 5]}',
                DateTime(2026, 7, 28 - i, 12),
                type: TypePhoto.capture,
              ),
            exemple(
              'suivante:c-meteo',
              DateTime(2026, 6, 17, 8, 15),
              type: TypePhoto.capture,
            ),
            for (final (i, n) in [
              'magnolia',
              'papillon',
              'cafe',
              'riviere',
              'lac',
              'velos',
              'corgi', //
            ].indexed)
              exemple('p$i:$n', DateTime(2026, 6, 26 - 2 * i, 15)),
          ])
          ..lourdes.addAll({
            for (var i = 0; i < 10; i++)
              'capture$i:${images[i % 5]}': 612000 + 41000 * i,
            'suivante:c-meteo': 540000,
            'p0:magnolia': 2800000,
            'p1:papillon': 2300000,
          });
    final tri = nouveau(g, graine);
    await tri.demarrer();
    // Le temps de chercher les codes QR, sans quoi rien n'est suggéré.
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (var i = 0; i < 10; i++) {
      tri.choisir(tri.courante!, supprimer: i != 4);
    }
    tri.repondre(TypePhoto.capture, Reponse.oui);
    return tri;
  }

  testWidgets(
    '1 suggestion et 4 habitudes',
    (t) => avecOmbres(() async {
      Tri? tri;
      await t.runAsync(() async {
        for (var g = 0; g < 60 && tri?.suggestion == null; g++) {
          tri = await habitude(g);
          for (var i = 0; i < 7 && tri!.suggestion == null; i++) {
            if (tri!.courante?.type != TypePhoto.autre) break;
            tri!.choisir(tri!.courante!, supprimer: false);
            await Future<void>.delayed(const Duration(milliseconds: 30));
          }
        }
      });
      final c = tri!.suggestion! as Comptage;
      expect((c.supprimees, c.total), (9, 10));
      await montrer(t, tri!, EcranTri(tri!));
      await enregistrer(t, '1');
      await montrer(t, tri!, EcranHabitudes(tri!), retour: true);
      await enregistrer(t, '4');
    }),
  );

  testWidgets(
    '2 vidéo',
    (t) => avecOmbres(() async {
      final g =
          GalerieExemple([
              exemple('v-chatons-1', DateTime(2026, 5, 3), secondes: 228),
              exemple('v-tortue-1', DateTime(2026, 7, 20), secondes: 125),
              exemple('v-fete-1', DateTime(2026, 5, 24), secondes: 92),
              exemple('v-voile-1', DateTime(2026, 7, 19), secondes: 70),
              exemple('v-balade-1', DateTime(2026, 4, 13), secondes: 38),
            ], Media.video)
            ..lourdes.addAll({
              'v-chatons-1': 1300000000,
              'v-tortue-1': 712000000,
              'v-fete-1': 524000000,
              'v-voile-1': 398000000,
              'v-balade-1': 82000000,
            });
      final tri = await demarre(t, g);
      await montrer(t, tri, EcranTri(tri));
      await enregistrer(t, '2');
    }),
  );

  testWidgets(
    '3 relecture',
    (t) => avecOmbres(() async {
      final poids = {
        'f-rue': 2800000, 'c-recette': 700000, 'f-velo': 2700000, //
        'p-courses': 2000000,
      };
      final g = GalerieExemple([
        for (final (i, n) in poids.keys.indexed)
          exemple(n, DateTime(2026, 7, 21 - i, 12)),
        exemple('barque', DateTime(2026, 6, 2)),
        exemple('lac', DateTime(2026, 6, 1)),
      ])..lourdes.addAll(poids);
      final tri = await demarre(t, g);
      while (poids.containsKey(tri.courante!.id)) {
        tri.choisir(tri.courante!, supprimer: true);
      }
      expect(tri.liste, hasLength(4));
      await montrer(t, tri, EcranRelecture(tri), retour: true);
      // Tout voir, puis remonter : le bouton annonce alors la suppression.
      final page = t.state<ScrollableState>(find.byType(Scrollable).first);
      page.position.jumpTo(page.position.maxScrollExtent);
      await attendre(t);
      page.position.jumpTo(0);
      await attendre(t);
      await enregistrer(t, '3');
    }),
  );

  testWidgets(
    '5 semblables',
    (t) => avecOmbres(() async {
      final g = GalerieExemple([
        for (final (i, n) in ['s1-a', 's1-b', 's1-c'].indexed)
          exemple(n, DateTime(2026, 6, 1, 15, 0, 40 - 10 * i)),
        exemple('lac', DateTime(2026, 5, 2)),
        exemple('chien', DateTime(2026, 5, 1)),
      ]);
      final tri = await demarre(t, g);
      expect(tri.groupe, hasLength(3));
      await montrer(t, tri, EcranTri(tri));
      await enregistrer(t, '5');
    }),
  );

  testWidgets(
    '6 geste',
    (t) => avecOmbres(() async {
      final g = GalerieExemple([
        exemple('chat', DateTime(2026, 7, 23)),
        exemple('glace', DateTime(2026, 7, 22)),
        for (final (i, n) in [
          'magnolia',
          'couchant',
          'montagne',
          'pizza',
        ].indexed)
          exemple(n, DateTime(2026, 6, 20 - i)),
      ])..lourdes.addAll({'glace': 4200000, 'chat': 3100000});
      final tri = await demarre(t, g);
      while (tri.courante!.id != 'glace') {
        tri.passer();
      }
      await montrer(t, tri, EcranTri(tri));
      final doigt = await t.startGesture(t.getCenter(find.byType(Carte)));
      for (var i = 0; i < 12; i++) {
        await doigt.moveBy(const Offset(10, 0));
      }
      await attendre(t);
      await enregistrer(t, '6');
      await doigt.cancel();
    }),
  );

  testWidgets(
    '7 rangement',
    (t) => avecOmbres(() async {
      const dossier = 'Pictures/Vacances/';
      final g = GalerieExemple([
        for (final (i, n) in [
          'couchant',
          'lac',
          'barque',
          'glace',
          'montagne',
          'velos',
          'riviere', //
        ].indexed)
          range(exemple(n, DateTime(2026, 7, 24 - i)), 'DCIM/Camera/'),
      ]);
      final tri = await demarre(t, g);
      final rangement = Rangement(tri);
      for (final p in rangement.aVoir(dossier).take(2)) {
        rangement.choisir(dossier, p, deplacer: true);
      }
      expect(rangement.aVoir(dossier).first.id, 'barque');
      await montrer(t, tri, EcranRangement(rangement, dossier));
      final doigt = await t.startGesture(t.getCenter(find.byType(Carte)));
      for (var i = 0; i < 12; i++) {
        await doigt.moveBy(const Offset(10, 0));
      }
      await attendre(t);
      await enregistrer(t, '7');
      await doigt.cancel();
    }),
  );
}
