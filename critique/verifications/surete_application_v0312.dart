import 'package:material_ui/material_ui.dart' show Text;
import 'package:swipe_photos/langues/francais.dart';
import 'package:swipe_photos/langues/anglais.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/apprentissage.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/conseils.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/gouts.dart';
import 'package:swipe_photos/image_photo.dart';
import 'package:swipe_photos/langue.dart';
import 'package:swipe_photos/langues/anglais.dart';
import 'package:swipe_photos/langues/francais.dart';
import 'package:swipe_photos/main.dart';
import 'langue_test.dart' show chargerPolices;
import 'package:swipe_photos/memoire.dart';
import 'package:swipe_photos/semblables.dart';
import 'package:swipe_photos/tri.dart';
import 'package:swipe_photos/videos.dart';

import 'gouts_test.dart' show regard;

final maintenant = DateTime(2026, 6, 1);

/// Une image PNG d'un pixel.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9'
  'awAAAABJRU5ErkJggg==',
);

/// Laisse le temps de décoder les images, ce que l'horloge des tests ne fait pas.
Future<void> images(WidgetTester t) async {
  await t.pumpAndSettle();
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await t.pumpAndSettle();
}

Photo photo(
  int i, {
  int largeur = 400,
  TypePhoto type = TypePhoto.autre,
  int modifiee = 0,
}) => Photo(
  id: '$i',
  date: DateTime(2026, 1, 28, 12).subtract(Duration(hours: i)),
  largeur: largeur,
  hauteur: 300,
  type: type,
  modifiee: modifiee,
);

/// La même photo dans un autre [dossier]. Android change aussi la date de
/// modification.
Photo range(Photo p, String dossier) => Photo(
  id: p.id,
  date: p.date,
  largeur: p.largeur,
  hauteur: p.hauteur,
  type: p.type,
  modifiee: p.modifiee + 1,
  dossier: dossier,
);

/// Une image de test : même [scene], même dessin. [flou] adoucit les détails.
Signature image(int scene, {bool flou = false}) {
  final h = Random(scene);
  final blocs = [for (var i = 0; i < 64; i++) h.nextInt(200)];
  final rgba = Uint8List(64 * 64 * 4);
  for (var i = 0; i < 64 * 64; i++) {
    final x = i % 64, y = i ~/ 64;
    final bruit = flou ? 0 : ((x + y).isEven ? 20 : 0);
    final v = blocs[(y ~/ 8) * 8 + x ~/ 8] + bruit;
    rgba.setAll(i * 4, [v, v, v, 255]);
  }
  return Signature.depuisRgba(64, 64, rgba);
}

class FausseGalerie implements Galerie {
  FausseGalerie(this.contenu, [this.media = Media.photo]);

  @override
  final Media media;

  List<Photo> contenu;
  Acces droit = Acces.complet;
  bool accepte = true;
  bool plante = false;
  bool verificationPlante = false;
  bool illisible = false;
  Uint8List? apercu = pixel;
  final avecCode = <String>{};
  final sansAnalyse = <String>{};
  final analysees = <String>[];
  Completer<void>? lenteur;
  Completer<void>? fermeture;

  /// Ce qui se passe pendant que la personne lit la confirmation.
  void Function()? pendantLaDemande;
  Set<String> recalcitrantes = {};
  Set<String> orphelines = {};
  Completer<void>? attente;
  final demandes = <List<String>>[];
  List<Photo> corbeille = [];
  final effacees = <List<String>>[];

  @override
  Future<Acces> acces() async => droit;
  @override
  Future<Acces> demanderAcces() async => droit;
  @override
  Future<void> choisirPhotos() async {}
  @override
  Future<void> ouvrirReglages() async {}
  @override
  Future<List<Photo>> photos() async {
    await attente?.future;
    return [...contenu];
  }

  final lourdes = <String, int>{};
  @override
  Future<int> poids(Photo photo) async {
    await peseeLente[photo.id]?.future;
    return lourdes[photo.id] ?? 2000000;
  }

  final peseeLente = <String, Completer<void>>{};
  bool poidsRapides = true;
  @override
  Future<Map<String, int>> tousLesPoids() async =>
      poidsRapides ? {...lourdes} : {};
  Map<String, DateTime> fins = {};
  @override
  Future<Map<String, DateTime>> finsDeCorbeille() async => fins;
  @override
  Future<Uri?> adresse(Photo video) async => null;
  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) async => apercu;
  int oublis = 0;
  bool oubliPlante = false;
  @override
  Future<void> oublierApercus() async {
    oublis++;
    if (oubliPlante) throw StateError('cache');
  }

  @override
  Future<bool> contientUnCode(Photo photo) async {
    analysees.add(photo.id);
    await lenteur?.future;
    if (sansAnalyse.contains(photo.id)) throw StateError('analyse');
    return avecCode.contains(photo.id);
  }

  /// Identifiant -> ce que voient les modèles. Sinon, l'analyse échoue.
  final regards = <String, Regard>{};
  final regardees = <String>[];

  @override
  Future<Regard> regard(Photo photo) async {
    regardees.add(photo.id);
    return regards[photo.id] ?? (throw StateError('modèle'));
  }

  /// Identifiant -> image. Sans image, la comparaison échoue.
  final images = <String, Signature>{};
  final signees = <String>[];

  @override
  Future<Signature> signature(Photo photo) async {
    signees.add(photo.id);
    return images[photo.id] ?? (throw StateError('image'));
  }

  @override
  Future<Lieu> lieu(Photo photo) async {
    if (illisible || orphelines.contains(photo.id)) return Lieu.inconnu;
    if (verificationPlante && demandes.isNotEmpty) throw StateError('lecture');
    if (corbeille.any((p) => p.empreinte == photo.empreinte)) {
      return Lieu.corbeille;
    }
    final vue = contenu.where((p) => p.id == photo.id).firstOrNull;
    if (vue == null) return Lieu.absente;
    return vue.empreinte == photo.empreinte && vue.modifiee == photo.modifiee
        ? Lieu.galerie
        : Lieu.changee;
  }

  @override
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot) async {
    demandes.add(ids(lot));
    pendantLaDemande?.call();
    if (demandes.length > 1) await fermeture?.future;
    if (plante) throw StateError('panne');
    if (!accepte) return {};
    final demandees = ids(lot).toSet();
    contenu = [
      for (final p in contenu)
        if (!demandees.contains(p.id) || recalcitrantes.contains(p.id)) p,
    ];
    corbeille = [
      ...corbeille,
      for (final p in lot)
        if (!recalcitrantes.contains(p.id)) p,
    ];
    return demandees;
  }

  @override
  Future<void> reessayerModeles() async {}

  final deplacements = <(String, List<String>)>[];
  @override
  Future<Set<String>> deplacer(List<Photo> lot, String dossier, {void Function(int faites)? avance}) async {
    deplacements.add((dossier, ids(lot)));
    if (plante) throw StateError('panne');
    if (!accepte) return {};
    final demandees = ids(lot).toSet().difference(recalcitrantes);
    contenu = [
      for (final p in contenu) demandees.contains(p.id) ? range(p, dossier) : p,
    ];
    return demandees;
  }

  @override
  Future<Set<String>> restaurer(List<Photo> lot) async {
    if (!accepte) return {};
    contenu = [...contenu, ...lot];
    corbeille = corbeille.where((p) => !ids(lot).contains(p.id)).toList();
    return ids(lot).toSet();
  }

  @override
  Future<Set<String>> effacer(List<Photo> lot) async {
    effacees.add(ids(lot));
    if (!accepte) return {};
    corbeille = corbeille.where((p) => !ids(lot).contains(p.id)).toList();
    return ids(lot).toSet();
  }
}

class GalerieMuette extends FausseGalerie {
  GalerieMuette(super.contenu);

  @override
  Future<Signature> signature(Photo photo) {
    signees.add(photo.id);
    return Completer<Signature>().future;
  }
}

class FausseMemoire implements Memoire {
  Map<String, bool> choix = {};
  Object? habitudes;
  bool pleine = false;
  Object? corbeille;
  Object? codes;
  Object? gouts;
  Object? regards;
  Object? rangement;
  bool? reponse;
  @override
  Future<Object?> lireGouts() async => gouts;
  @override
  Future<void> ecrireGouts(Object g) async => gouts = jsonDecode(jsonEncode(g));
  @override
  Future<Object?> lireRegards() async => regards;
  @override
  Future<void> ecrireRegards(Object r) async =>
      regards = jsonDecode(jsonEncode(r));
  @override
  Future<Object?> lireRangement() async => rangement;
  @override
  Future<void> ecrireRangement(Object r) async =>
      rangement = jsonDecode(jsonEncode(r));
  @override
  Future<bool?> lireReponse() async => reponse;
  @override
  Future<void> ecrireReponse(bool oui) async => reponse = oui;
  @override
  Future<Object?> lireCodes() async => codes;
  @override
  Future<void> ecrireCodes(Object c) async => codes = jsonDecode(jsonEncode(c));
  @override
  Future<Object?> lireCorbeille() async => corbeille;
  @override
  Future<void> ecrireCorbeille(Object c) async {
    if (pleine) throw StateError('mémoire pleine');
    corbeille = jsonDecode(jsonEncode(c));
  }

  @override
  Future<Map<String, bool>> lire() async => {...choix};
  @override
  Future<void> ecrire(Map<String, bool> c) async {
    if (pleine) throw StateError('mémoire pleine');
    choix = c;
  }

  @override
  Future<Object?> lireHabitudes() async => habitudes;
  @override
  Future<void> ecrireHabitudes(Object h) async => habitudes = h;
}

/// L'application avec le tri de vidéos [videos], sans vidéo par défaut.
/// En français, sauf si [langue] dit autre chose.
/// Les conseils sont déjà vus, sauf si [conseils] dit autre chose.
Application application(
  Tri photos, [
  Tri? videos,
  Langue? langue,
  Conseils? conseils,
]) => Application(
  photos,
  Videos(
    photos,
    videos ?? Tri(FausseGalerie([], Media.video), FausseMemoire()),
  ),
  langue ?? (Langue()..choisir('fr')),
  conseils ?? Conseils.vus(),
);

List<String> ids(Iterable<Photo> l) => [for (final p in l) p.id];

/// Un écran de téléphone courant, plutôt que le carré large par défaut.
void telephone(WidgetTester t) {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(393, 852);
  addTearDown(t.view.reset);
}

void main() {
  late FausseGalerie galerie;
  late FausseMemoire memoire;
  late Tri tri;

  Tri nouveau() =>
      Tri(galerie, memoire, hasard: Random(1), horloge: () => maintenant);

  Future<void> preparer(
    int nombre, {
    TypePhoto type = TypePhoto.autre,
    void Function()? regler,
  }) async {
    galerie = FausseGalerie([
      for (var i = 0; i < nombre; i++) photo(i, type: type),
    ]);
    regler?.call();
    memoire = FausseMemoire();
    tri = nouveau();
    await tri.demarrer();
  }

  /// L'ordre contient du hasard : on rend l'identifiant de la photo triée.
  String swipe(bool supprimer) {
    final p = tri.courante!;
    expect(tri.choisir(p, supprimer: supprimer), isTrue);
    return p.id;
  }

  Future<Bilan> toutSupprimer() => tri.supprimer(tri.liste);

  test('un swipe ne supprime rien, il remplit la liste', () async {
    await preparer(3);
    final a = swipe(true);
    swipe(false);
    expect(ids(tri.liste), [a]);
    expect(tri.restantes, 1);
    expect(galerie.contenu, hasLength(3));
    expect(galerie.demandes, isEmpty);
  });

  test('la liste part en une demande, les autres photos restent', () async {
    await preparer(4);
    final a = swipe(true), b = swipe(false), c = swipe(true);
    final bilan = await toutSupprimer();
    expect((bilan.nombre, bilan.octets, bilan.restees), (2, 4000000, 0));
    expect(galerie.demandes, [
      [a, c],
    ]);
    expect(ids(galerie.contenu), contains(b));
    expect(galerie.contenu, hasLength(2));
    expect(tri.liste, isEmpty);
    expect(tri.peutAnnuler, isFalse);
  });

  test('une photo ajoutée après la relecture ne part pas', () async {
    await preparer(3);
    final a = swipe(true);
    final relues = tri.liste;
    final b = swipe(true);
    await tri.supprimer(relues);
    expect(galerie.demandes, [
      [a],
    ]);
    expect(ids(tri.liste), [b]);
  });

  test('un choix sur une photo qui n’est plus à trier est ignoré', () async {
    await preparer(3);
    final ancienne = tri.courante!;
    tri.passer();
    expect(tri.choisir(ancienne, supprimer: true), isFalse);
    expect(tri.liste, isEmpty);
  });

  test('un refus ou une panne laisse la liste intacte', () async {
    await preparer(2);
    final a = swipe(true);
    galerie.accepte = false;
    final refus = await toutSupprimer();
    expect((refus.nombre, refus.restees, refus.erreur), (0, 1, false));
    galerie.plante = true;
    final panne = await toutSupprimer();
    expect((panne.nombre, panne.restees, panne.erreur), (0, 1, true));
    expect(ids(tri.liste), [a]);
    expect(tri.occupe, isFalse);
    expect(tri.peutAnnuler, isTrue);
  });

  test('une photo encore présente n’est pas annoncée supprimée', () async {
    await preparer(3);
    swipe(true);
    final b = swipe(true);
    galerie.recalcitrantes = {b};
    final bilan = await toutSupprimer();
    expect((bilan.nombre, bilan.incertaines), (1, 1));
    expect(ids(tri.liste), [b]);
  });

  test('sans vérification possible, le bilan le dit', () async {
    await preparer(2);
    swipe(true);
    galerie.verificationPlante = true;
    final bilan = await toutSupprimer();
    expect((bilan.nombre, bilan.incertaines, bilan.restees), (0, 1, 0));
  });

  test('une entrée sans fichier ne bloque pas les autres', () async {
    await preparer(3);
    final a = swipe(true), b = swipe(true);
    galerie.orphelines = {a};
    final bilan = await toutSupprimer();
    expect((bilan.nombre, bilan.introuvables), (1, 1));
    expect(galerie.demandes, [
      [b],
    ]);
  });

  test('une photo remplacée depuis le chargement n’est pas demandée', () async {
    await preparer(1);
    swipe(true);
    galerie.contenu = [photo(0, largeur: 999)];
    expect((await toutSupprimer()).introuvables, 1);
    expect(galerie.demandes, isEmpty);
  });

  test('un très gros lot est découpé', () async {
    await preparer(Tri.tailleLot + 1);
    while (tri.courante != null) {
      swipe(true);
    }
    expect((await toutSupprimer()).nombre, Tri.tailleLot + 1);
    expect([for (final d in galerie.demandes) d.length], [Tri.tailleLot, 1]);
  });

  test('une photo retouchée pendant la première demande ne part pas', () async {
    await preparer(Tri.tailleLot + 2);
    while (tri.courante != null) {
      swipe(true);
    }
    final retouchee = tri.liste.last.id;
    galerie.pendantLaDemande = () => galerie.contenu = [
      for (final p in galerie.contenu)
        p.id == retouchee ? photo(int.parse(p.id), modifiee: 5) : p,
    ];
    final bilan = await toutSupprimer();
    expect((bilan.nombre, bilan.introuvables), (Tri.tailleLot + 1, 1));
    expect(galerie.demandes.last, isNot(contains(retouchee)));
    expect(ids(galerie.contenu), [retouchee]);
  });

  test('annuler remet la photo devant, même après « Passer »', () async {
    await preparer(3);
    final a = swipe(true);
    final b = tri.courante!.id;
    tri.passer();
    expect(tri.courante!.id, isNot(b));
    tri.annuler();
    expect(tri.courante!.id, b);
    tri.annuler();
    expect(tri.courante!.id, a);
    expect(tri.liste, isEmpty);
    expect(tri.restantes, 3);
    expect(tri.peutAnnuler, isFalse);
  });

  test('garder pendant la relecture protège la photo', () async {
    await preparer(3);
    final a = swipe(true);
    swipe(true);
    final relues = tri.liste;
    tri.changer(relues.first, supprimer: false);
    await tri.supprimer(relues);
    expect(ids(galerie.contenu), contains(a));
    expect(galerie.contenu, hasLength(2));
  });

  test('les choix sont retrouvés au prochain lancement', () async {
    await preparer(3);
    final a = swipe(true);
    swipe(false);
    await pumpEventQueue();
    final suivant = nouveau();
    await suivant.demarrer();
    expect(ids(suivant.liste), [a]);
    expect(suivant.restantes, 1);
  });

  test('un accès partiel changé ne fait pas perdre les choix', () async {
    await preparer(3);
    final a = swipe(true);
    final toutes = galerie.contenu;
    galerie.contenu = [photo(8), photo(9)];
    await tri.choisirPhotos();
    expect(tri.liste, isEmpty);
    swipe(false);
    galerie.contenu = toutes;
    await tri.choisirPhotos();
    expect(ids(tri.liste), [a]);
  });

  test('aucun choix pendant un chargement', () async {
    await preparer(3);
    swipe(true);
    final gardee = tri.liste.single;
    galerie.attente = Completer();
    final chargement = tri.choisirPhotos();
    await pumpEventQueue();
    expect(tri.choisir(tri.courante!, supprimer: true), isFalse);
    tri.changer(gardee, supprimer: false);
    expect((await tri.supprimer([gardee])).erreur, isTrue);
    galerie.attente!.complete();
    await chargement;
    expect(ids(tri.liste), [gardee.id]);
    expect(galerie.demandes, isEmpty);
  });

  test('un identifiant réattribué à une autre photo est ignoré', () async {
    await preparer(1);
    swipe(true);
    await pumpEventQueue();
    galerie.contenu = [photo(0, largeur: 999)];
    final suivant = nouveau();
    await suivant.demarrer();
    expect(suivant.liste, isEmpty);
    expect(suivant.courante!.id, '0');
  });

  test('le tri avance mois par mois, les photos passées à la fin', () async {
    Photo le(int mois, int jour) => Photo(
      id: '$mois-$jour',
      date: DateTime(2026, mois, jour),
      largeur: 4,
      hauteur: 3,
    );
    galerie = FausseGalerie([
      for (final m in [4, 3, 2])
        for (var j = 20; j > 0; j--) le(m, j),
    ]);
    memoire = FausseMemoire();
    tri = nouveau();
    await tri.demarrer();
    final passee = tri.courante!.id;
    tri.passer();
    final vus = <String>[];
    while (tri.courante != null) {
      vus.add(swipe(false));
    }
    expect(vus, hasLength(60));
    expect(vus.toSet(), hasLength(60));
    expect(vus.last, passee);
    final mois = [for (final v in vus.take(59)) int.parse(v.split('-').first)];
    expect(mois, [...mois]..sort((a, b) => b - a));
  });

  group('défauts trouvés à la relecture', () {
    test('1. fermée pendant une suppression, rien n’est oublié', () async {
      await preparer(Tri.tailleLot + 1);
      while (tri.courante != null) {
        swipe(true);
      }
      galerie.fermeture = Completer(); // la 2e demande ne répond jamais
      unawaited(toutSupprimer());
      await pumpEventQueue(times: 2000);
      expect(galerie.demandes, hasLength(2));
      final suivant = nouveau();
      await suivant.demarrer();
      expect(suivant.corbeille, hasLength(Tri.tailleLot));
      // Demande interrompue : on ne sait pas, donc à retrier.
      expect((suivant.liste.length, suivant.restantes), (0, 1));
    });

    test('1. fermée pendant la première demande déjà acceptée', () async {
      await preparer(2);
      final a = swipe(true);
      await pumpEventQueue();
      final p = galerie.contenu.firstWhere((p) => p.id == a);
      memoire.corbeille = {
        'liberes': 0,
        'photos': <Object>[],
        'enCours': [p.versJson()],
      };
      galerie
        ..contenu = [...galerie.contenu.where((p) => p.id != a)]
        ..corbeille = [p];
      final suivant = nouveau();
      await suivant.demarrer();
      expect(ids(suivant.corbeille), [a]);
    });

    test('2. restaurée hors de l’application, elle est gardée', () async {
      await preparer(3);
      final a = swipe(true);
      await toutSupprimer();
      // Un vieux « à supprimer » resté en mémoire ne doit pas revenir.
      memoire.choix[galerie.corbeille.single.empreinte] = true;
      await galerie.restaurer(galerie.corbeille);
      final suivant = nouveau();
      await suivant.demarrer();
      expect(ids(suivant.liste), isNot(contains(a)));
      expect(suivant.corbeille, isEmpty);
      expect(suivant.restantes, 2);
    });

    test('3. une vérification ratée ne vide pas la corbeille', () async {
      await preparer(2);
      final a = swipe(true);
      await toutSupprimer();
      galerie.illisible = true;
      final rate = nouveau();
      await rate.demarrer();
      expect(ids(rate.corbeille), [a]);
      // Introuvable un moment (carte SD), puis de retour.
      final sauvees = galerie.corbeille;
      galerie
        ..illisible = false
        ..corbeille = [];
      final sans = nouveau();
      await sans.demarrer();
      expect(sans.corbeille, isEmpty);
      await pumpEventQueue();
      galerie.corbeille = sauvees;
      final avec = nouveau();
      await avec.demarrer();
      expect(ids(avec.corbeille), [a]);
    });

    test(
      '4. mémoire pleine : prévenir, ne rien supprimer, réessayer',
      () async {
        await preparer(2);
        swipe(true);
        await pumpEventQueue();
        memoire.pleine = true;
        tri.changer(tri.liste.single, supprimer: false);
        await pumpEventQueue();
        expect(tri.memoireEnPanne, isTrue);
        swipe(true);
        final bilan = await toutSupprimer();
        expect((bilan.memoireEnPanne, bilan.nombre), (true, 0));
        expect(galerie.demandes, isEmpty);
        memoire.pleine = false;
        expect(await tri.reessayer(), isTrue);
        final suivant = nouveau();
        await suivant.demarrer();
        expect(suivant.liste, hasLength(1));
      },
    );

    for (final (nom, recharger) in <(String, Future<void> Function())>[
      (
        'une autre photo a changé',
        () async {
          galerie.contenu = [
            for (final p in galerie.contenu)
              p.id == tri.liste.last.id
                  ? photo(int.parse(p.id), modifiee: 5)
                  : p,
          ];
          await toutSupprimer();
        },
      ),
      ('« Choisir d’autres photos »', () => tri.choisirPhotos()),
    ]) {
      test('4. mémoire pleine, une photo gardée le reste : $nom', () async {
        await preparer(4);
        final gardee = swipe(true);
        swipe(true);
        final corbeille = swipe(true);
        await tri.supprimer([tri.liste.firstWhere((p) => p.id == corbeille)]);
        await pumpEventQueue();
        expect(memoire.choix.values.where((s) => s), hasLength(2));

        memoire.pleine = true;
        tri.changer(
          tri.liste.firstWhere((p) => p.id == gardee),
          supprimer: false,
        );
        await pumpEventQueue();
        await recharger();
        // Même si la place n'est pas revenue pendant le rechargement.
        await tri.choisirPhotos();
        expect(ids(tri.liste), isNot(contains(gardee)));
        expect(ids(tri.corbeille), [corbeille]);

        memoire.pleine = false;
        await tri.reessayer();
        await toutSupprimer();
        expect(ids(galerie.contenu), contains(gardee));
        final suivant = nouveau();
        await suivant.demarrer();
        expect(ids(suivant.liste), isNot(contains(gardee)));
      });
    }

    test('5. une photo retouchée entre-temps ne part pas', () async {
      await preparer(1);
      swipe(true);
      galerie.contenu = [photo(0, modifiee: 5)];
      expect((await toutSupprimer()).introuvables, 1);
      expect(galerie.demandes, isEmpty);
    });

    testWidgets('6. sans aperçu affiché, une photo ne part pas', (t) async {
      await preparer(2);
      swipe(true);
      galerie.apercu = null;
      telephone(t);
      await t.pumpWidget(application(tri));
      await images(t);
      await t.tap(find.text('Vérifier'));
      await images(t);
      expect(
        find.textContaining('1 photo pas encore affichée :'),
        findsOneWidget,
      );
      await t.tap(find.text('Supprimer'), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(galerie.demandes, isEmpty);
    });

    testWidgets('7. deux appuis rapides ne marquent qu’une photo', (t) async {
      await preparer(4);
      telephone(t);
      await t.pumpWidget(application(tri));
      await images(t);
      await t.tap(find.text('Supprimer'));
      await t.pump(const Duration(milliseconds: 80));
      await t.tap(find.text('Supprimer'));
      await t.pumpAndSettle();
      expect(tri.liste, hasLength(1));
      await t.tap(find.text('Supprimer'));
      await t.pumpAndSettle();
      expect(tri.liste, hasLength(2));
    });

    testWidgets('le doigt qui reste après un zoom ne choisit rien', (t) async {
      await preparer(2);
      telephone(t);
      await t.pumpWidget(application(tri));
      await images(t);
      final c = t.getCenter(find.byType(Carte));
      final un = await t.startGesture(c - const Offset(20, 0), pointer: 1);
      final deux = await t.startGesture(c + const Offset(20, 0), pointer: 2);
      Future<void> glisser(double dx) async {
        for (var i = 0; i < 6; i++) {
          await un.moveBy(Offset(dx, 0));
          await t.pump(const Duration(milliseconds: 16));
        }
      }

      await glisser(-20);
      await deux.up();
      await t.pump(const Duration(milliseconds: 50));
      await glisser(-40);
      await un.up();
      await t.pumpAndSettle();
      expect(tri.liste, isEmpty);

      await t.drag(find.byType(Carte), const Offset(-250, 0));
      await t.pumpAndSettle();
      expect(tri.liste, hasLength(1), reason: 'un seul doigt choisit encore');
    });

    testWidgets('un geste commencé à côté de la photo choisit aussi', (
      t,
    ) async {
      await preparer(3);
      telephone(t);
      await t.pumpWidget(application(tri));
      await images(t);
      final zone = t.getRect(find.byType(Carte));
      final image = t.getRect(
        find.descendant(
          of: find.byType(Carte),
          matching: find.byType(ImagePhoto),
        ),
      );
      final dessus = zone.topCenter + const Offset(0, 12);
      final cote = zone.centerRight - const Offset(4, 0);
      expect(image.contains(dessus) || image.contains(cote), isFalse);
      // Un appui à côté n'ouvre rien.
      await t.tapAt(dessus);
      await t.pumpAndSettle();
      expect(find.byType(Carte), findsOneWidget);
      await t.dragFrom(dessus, const Offset(-200, 0));
      await t.pumpAndSettle();
      expect(tri.liste, hasLength(1));
      await t.dragFrom(cote - const Offset(220, 0), const Offset(200, 0));
      await t.pumpAndSettle();
      expect((tri.liste.length, tri.restantes), (1, 1));
    });

    testWidgets('écarter deux doigts ne choisit rien', (t) async {
      await preparer(2);
      telephone(t);
      await t.pumpWidget(application(tri));
      await images(t);
      final c = t.getCenter(find.byType(Carte));
      final un = await t.startGesture(c - const Offset(20, 0), pointer: 1);
      final deux = await t.startGesture(c + const Offset(20, 0), pointer: 2);
      for (var i = 0; i < 6; i++) {
        await un.moveBy(const Offset(-25, 0));
        await deux.moveBy(const Offset(5, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await deux.up();
      await un.moveBy(const Offset(-60, 0));
      await un.up();
      await t.pumpAndSettle();
      expect(tri.liste, isEmpty);
      expect(tri.restantes, 2);
    });
  });

  group('corbeille', () {
    test(
      'la place n’est libérée qu’après une suppression définitive',
      () async {
        await preparer(3);
        swipe(true);
        swipe(true);
        await toutSupprimer();
        expect(tri.corbeille, hasLength(2));
        expect(tri.octetsLiberes, 0);
        expect(galerie.effacees, isEmpty);
        galerie.accepte = false;
        expect((await tri.effacer(tri.corbeille)).nombre, 0);
        expect((tri.corbeille.length, tri.octetsLiberes), (2, 0));
        galerie.accepte = true;
        await pumpEventQueue();
        final suivant = nouveau(); // la corbeille survit au redémarrage
        await suivant.demarrer();
        expect((await suivant.effacer(suivant.corbeille)).nombre, 2);
        expect((suivant.corbeille.length, suivant.octetsLiberes), (0, 4000000));
        expect(galerie.contenu, hasLength(1));
      },
    );

    test('une photo reprise est gardée et ne revient pas au tri', () async {
      await preparer(3, type: TypePhoto.capture);
      final a = swipe(true);
      await toutSupprimer();
      expect(await tri.restaurer(tri.corbeille), 1);
      expect(ids(galerie.contenu), contains(a));
      expect(tri.corbeille, isEmpty);
      expect(tri.comptage(TypePhoto.capture).gardees, 1);
      await pumpEventQueue();
      final suivant = nouveau();
      await suivant.demarrer();
      expect((suivant.restantes, suivant.liste.length), (2, 0));
    });

    test('les aperçus gardés disparaissent avec les photos', () async {
      await preparer(3);
      expect(galerie.oublis, 1); // à l'ouverture
      swipe(true);
      await toutSupprimer();
      galerie.accepte = false;
      await tri.effacer(tri.corbeille);
      expect(galerie.oublis, 1); // refus : rien n'a disparu
      galerie.accepte = true;
      expect((await tri.effacer(tri.corbeille)).nombre, 1);
      expect(galerie.oublis, 2);
    });

    test('des aperçus impossibles à effacer ne bloquent rien', () async {
      await preparer(3, regler: () => galerie.oubliPlante = true);
      expect(tri.etat, Etat.pret);
      swipe(true);
      await toutSupprimer();
      expect((await tri.effacer(tri.corbeille)).nombre, 1);
      expect(tri.occupe, isFalse);
    });

    test('seule une photo de la corbeille peut être effacée', () async {
      await preparer(2);
      swipe(true);
      expect((await tri.effacer(tri.liste)).nombre, 0);
      expect(galerie.effacees, isEmpty);
    });
  });

  group('photos semblables', () {
    /// [scenes] : une image par photo, prises à 10 secondes d'écart.
    Future<void> serie(
      List<int> scenes, {
      TypePhoto type = TypePhoto.autre,
      Set<int> floues = const {},
      List<int>? largeurs,
      int secondes = 10,
      int Function(int)? moment,
    }) async {
      galerie = FausseGalerie([
        for (var i = 0; i < scenes.length; i++)
          Photo(
            id: '$i',
            date: DateTime(
              2026,
              1,
              28,
              12,
            ).subtract(Duration(seconds: moment?.call(i) ?? i * secondes)),
            largeur: largeurs?[i] ?? 400,
            hauteur: 300,
            type: type,
          ),
      ]);
      for (final (i, scene) in scenes.indexed) {
        galerie.images['$i'] = image(scene, flou: floues.contains(i));
      }
      memoire = FausseMemoire();
      tri = nouveau();
      await tri.demarrer();
      await pumpEventQueue();
    }

    Set<String>? groupe() => tri.groupe?.map((p) => p.id).toSet();

    String boutons(WidgetTester t) => [
      for (final e in t.widgetList<Text>(find.byType(Text))) e.data ?? '',
    ].where((s) => s.contains('arder') || s.contains('upprimer')).join(' | ');
    Finder tuileC(int n) => find.bySemanticsLabel(RegExp('^Photo $n(,|\$)'));
    Future<void> grilleC(WidgetTester t, int n, {bool voir = true}) async {
      telephone(t);
      await t.runAsync(() => serie(List.filled(n, 1)));
      await t.pumpWidget(application(tri));
      await images(t);
      if (voir) {
        await t.tap(find.text('Voir les $n ensemble'));
        await images(t);
      }
    }

    testWidgets('A pincer sur deux photos voisines', (t) async {
      await grilleC(t, 2);
      final a = await t.startGesture(t.getCenter(tuileC(1)), pointer: 1);
      final b = await t.startGesture(t.getCenter(tuileC(2)), pointer: 2);
      for (var i = 0; i < 12; i++) {
        await a.moveBy(const Offset(-10, 0));
        await b.moveBy(const Offset(10, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await t.pumpAndSettle();
      print('A ${t.getCenter(tuileC(1))} ${t.getCenter(tuileC(2))} ${boutons(t)}'); print('A liste=${ids(tri.liste)} groupe=${tri.groupe?.length}');
    });

    testWidgets('A2 deux doigts l un apres l autre', (t) async {
      await grilleC(t, 2);
      final a = await t.startGesture(t.getCenter(tuileC(1)), pointer: 11);
      final b = await t.startGesture(t.getCenter(tuileC(2)), pointer: 12);
      for (var i = 0; i < 12; i++) {
        await a.moveBy(const Offset(-15, 0));
        await t.pump(const Duration(milliseconds: 16));
        await b.moveBy(const Offset(15, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await b.up();
      await t.pump();
      print('A2 apres un doigt leve : ${boutons(t)}');
      await a.up();
      await t.pumpAndSettle();
      print('A2 liste=${ids(tri.liste)} groupe=${tri.groupe?.length} ${boutons(t)}');
    });

    testWidgets('B se raviser en glissant a droite', (t) async {
      await grilleC(t, 4);
      await t.drag(tuileC(1), const Offset(-150, 0));
      await t.pumpAndSettle();
      print('B gauche : ${boutons(t)}');
      await t.drag(tuileC(1), const Offset(150, 0));
      await t.pumpAndSettle();
      print('B droite : ${boutons(t)}');
      await t.pump(const Duration(seconds: 1));
      expect(find.textContaining('upprimer 3'), findsNothing);
      await t.tap(find.text('Garder les 4'));
      await t.pumpAndSettle();
      print('B liste=${ids(tri.liste)}');
    });

    testWidgets('C garder une seule puis voir ensemble', (t) async {
      await grilleC(t, 4, voir: false);
      await t.drag(find.byType(Carte), const Offset(200, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Voir les 4 ensemble'));
      await images(t);
      print('C : ${boutons(t)}');
    });

    testWidgets('G passer, choix en cours, annuler', (t) async {
      telephone(t);
      await t.runAsync(() => serie([1, 1, 1, 2, 3], moment: (i) => i < 3 ? i * 10 : i * 5000));
      await t.pumpWidget(application(tri));
      await images(t);
      for (var k = 0; k < 6 && tri.groupe == null; k++) {
        tri.passer();
        await images(t);
      }
      print('G groupe=${ids(tri.groupe ?? [])} restantes=${tri.restantes}');
      await t.drag(find.byType(Carte), const Offset(-200, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Passer'));
      await t.pumpAndSettle();
      print('G passe : liste=${ids(tri.liste)} courante=${tri.courante?.id} groupe=${tri.groupe?.length} restantes=${tri.restantes}');
      await t.tap(find.byTooltip('Annuler le dernier choix'));
      await t.pumpAndSettle();
      print('G annule : liste=${ids(tri.liste)} groupe=${ids(tri.groupe ?? [])} restantes=${tri.restantes} ${boutons(t)}');
    });

    testWidgets('H bouton Garder dans la grille, puis swipe, puis relache', (t) async {
      await grilleC(t, 4);
      await t.tap(tuileC(1));
      await t.pumpAndSettle();
      print('H bouton : ${boutons(t)}');
      await t.drag(tuileC(2), const Offset(150, 0));
      await t.pumpAndSettle();
      print('H + swipe droite : ${boutons(t)}');
      expect(find.textContaining('upprimer 2'), findsNothing);
    });

    testWidgets('I apres un pincement, un seul doigt choisit encore', (t) async {
      await grilleC(t, 3);
      final a = await t.startGesture(t.getCenter(tuileC(1)), pointer: 21);
      final b = await t.startGesture(t.getCenter(tuileC(2)), pointer: 22);
      await a.cancel();
      await b.moveBy(const Offset(60, 0));
      await b.up();
      await t.pumpAndSettle();
      await t.drag(tuileC(1), const Offset(-150, 0));
      await t.pumpAndSettle();
      expect(find.text('Garder 2, supprimer 1'), findsOneWidget);
    });

    test('D avis limites', () {
      Qualite q(double n, {double clarte = 120, int points = 100}) =>
          (points: points, nettete: n, clarte: clarte, brule: 0);
      for (final g in [
        [q(100, clarte: 20), q(82)],
        [q(100, clarte: 20), q(82), q(82, clarte: 20)],
        [q(0), q(0)],
        [q(0), q(0), q(0)],
      ]) {
        final a = donnerAvis(g);
        print('D $a\n   ${const Francais().avisGroupe(a)}\n   ${const Anglais().avisGroupe(a)}');
      }
    });

    for (final dx in [-60.0, -120.0]) {
      testWidgets('E geste interrompu par le telephone $dx', (t) async {
        telephone(t);
        await preparer(3);
        await t.pumpWidget(application(tri));
        await images(t);
        final z = t.getRect(find.byType(Carte));
        final g = await t.startGesture(z.centerRight - const Offset(2, 0));
        for (var i = 0; i < 6; i++) {
          await g.moveBy(Offset(dx / 6, 0), timeStamp: Duration(milliseconds: 16 * (i + 1)));
          await t.pump(const Duration(milliseconds: 16));
        }
        await g.cancel();
        await t.pumpAndSettle();
        print('E $dx liste=${ids(tri.liste)}');
      });
    }

    for (final (taille, echelle) in [(const Size(320, 568), 1.0), (const Size(320, 568), 2.0), (const Size(393, 852), 2.0)]) {
      testWidgets('F petit ecran $taille $echelle', (t) async {
        t.view..devicePixelRatio = 1..physicalSize = taille;
        t.platformDispatcher.textScaleFactorTestValue = echelle;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await t.runAsync(() => serie([1, 1, 1], floues: {0, 2}));
        await t.pumpWidget(application(tri));
        await images(t);
        print('F $taille x$echelle photo=${t.getSize(find.byType(ImagePhoto).first)} carte=${t.getSize(find.byType(Carte))} err=${t.takeException()}');
        final v = find.text('Voir les 3 ensemble');
        await t.tap(v);
        await images(t);
        print('   grille err=${t.takeException()}');
      });
    }


    test('elles sont montrées ensemble, sans rien décider', () async {
      await serie([1, 1, 1]);
      expect(groupe(), {'0', '1', '2'});
      expect(tri.liste, isEmpty);
      expect(tri.choisirGroupe(tri.groupe!, {'1'}), isTrue);
      expect(ids(tri.liste).toSet(), {'0', '2'});
      expect(tri.courante, isNull);
      final bilan = await toutSupprimer();
      expect((bilan.nombre, bilan.dernieres), (2, 0));
      expect(ids(galerie.contenu), ['1']);
    });

    test('images différentes ou moments éloignés : pas de groupe', () async {
      await serie([1, 2, 3]);
      expect(groupe(), isNull);
      await serie([1, 1], secondes: 200);
      expect(groupe(), isNull);
      expect(galerie.signees, isEmpty, reason: 'rien à comparer');
    });

    test('annuler rend tout le groupe', () async {
      await serie([1, 1, 1]);
      tri.choisirGroupe(tri.groupe!, {'0'});
      tri.annuler();
      expect(tri.liste, isEmpty);
      expect(tri.restantes, 3);
      expect(groupe(), {'0', '1', '2'});
    });

    test('passer un groupe : il revient à la fin, sans aucun choix', () async {
      await serie([1, 1, 2]);
      expect(groupe(), {'0', '1'});
      tri.passer();
      expect(tri.courante!.id, '2');
      expect(tri.restantes, 3);
      tri.annuler();
      expect(groupe(), {'0', '1'});
      tri.passer();
      swipe(false);
      expect(groupe(), {'0', '1'});
      expect(tri.peutPasser, isFalse, reason: 'plus rien d’autre à montrer');
      expect(tri.liste, isEmpty);
    });

    test('tout supprimer reste possible, par un geste explicite', () async {
      await serie([1, 1]);
      tri.choisirGroupe(tri.groupe!, {});
      expect((await toutSupprimer()).nombre, 2);
    });

    for (final redemarrer in [false, true]) {
      for (final (nom, abimer) in <(String, void Function())>[
        (
          'effacée ailleurs',
          () => galerie.contenu.removeWhere((p) => p.id == '1'),
        ),
        ('illisible', () => galerie.orphelines.add('1')),
      ]) {
        test('la photo gardée est $nom : une autre est épargnée'
            '${redemarrer ? ', même après un redémarrage' : ''}', () async {
          await serie([1, 1, 1], largeurs: [300, 400, 380]);
          tri.choisirGroupe(tri.groupe!, {'1'});
          await pumpEventQueue();
          abimer();
          if (redemarrer) {
            tri = nouveau();
            await tri.demarrer();
          }
          final bilan = await toutSupprimer();
          expect((bilan.nombre, bilan.dernieres, bilan.restees), (1, 1, 0));
          expect(galerie.demandes.single, ['0'], reason: 'la 2 est meilleure');
          expect(tri.liste, isEmpty);
        });
      }
    }

    for (final redemarrer in [false, true]) {
      test('suppression définitive : la dernière copie est mise de côté'
          '${redemarrer ? ', même après un redémarrage' : ''}', () async {
        await serie([1, 1, 1], largeurs: [300, 400, 380]);
        tri.choisirGroupe(tri.groupe!, {'1'});
        expect((await toutSupprimer()).nombre, 2);
        await pumpEventQueue();
        galerie.contenu = []; // la photo gardée est effacée ailleurs
        if (redemarrer) {
          tri = nouveau();
          await tri.demarrer();
        }
        final (:nombre, :dernieres) = await tri.effacer(tri.corbeille);
        expect(nombre, 1);
        expect(ids(dernieres), ['2']);
        expect(ids(tri.corbeille), ['2']);
        // Un deuxième appui ne passe pas outre, une confirmation si.
        expect((await tri.effacer(tri.corbeille)).nombre, 0);
        final fin = await tri.effacer(dernieres, memeLesDernieres: true);
        expect(fin.nombre, 1);
        expect(tri.corbeille, isEmpty);
      });
    }

    test('suppression définitive normale si la photo gardée est là', () async {
      await serie([1, 1, 1]);
      tri.choisirGroupe(tri.groupe!, {'1'});
      await toutSupprimer();
      final fin = await tri.effacer(tri.corbeille);
      expect(fin.nombre, 2);
      expect(fin.dernieres, isEmpty);
    });

    test('hésiter en relecture ne retire pas la protection', () async {
      await serie([1, 1, 1]);
      tri.choisirGroupe(tri.groupe!, {'1'});
      for (final p in tri.liste) {
        tri.changer(p, supprimer: false);
        tri.changer(p, supprimer: true);
      }
      galerie.contenu.removeWhere((p) => p.id == '1');
      final bilan = await toutSupprimer();
      expect((bilan.nombre, bilan.dernieres), (1, 1));
    });

    for (final sort in ['à la corbeille', 'effacées', 'reprises']) {
      test('rafale de 14, les 11 premières $sort', () async {
        await serie([for (var i = 0; i < 14; i++) 1]);
        final un = tri.groupe!;
        expect(un, hasLength(12));
        tri.choisirGroupe(un, {un.first.id});
        await toutSupprimer();
        final parties = tri.corbeille;
        expect(parties, hasLength(11));
        if (sort == 'effacées') await tri.effacer(parties);
        if (sort == 'reprises') await tri.restaurer(parties);
        // Recalcule tout ce qui dépend des voisines.
        tri.toutOublier();
        await pumpEventQueue();
        final deux = tri.groupe!;
        expect(deux, hasLength(2));
        expect(ids(deux).toSet().intersection(ids(un).toSet()), isEmpty);
        expect(tri.choisirGroupe(deux, {deux.first.id}), isTrue);
        expect(ids(tri.liste), [deux.last.id]);
        expect(tri.gardees, isNotEmpty);
        expect(await tri.reessayer(), isTrue);
        expect((await toutSupprimer()).nombre, 1);
        expect(tri.courante, isNull);
      });
    }

    test('un choix sur une photo disparue ne bloque rien', () async {
      await serie([1, 2, 3]);
      final p = tri.courante!;
      tri.choisir(p, supprimer: true);
      await toutSupprimer();
      // Le téléphone ne répond plus : on ne sait pas où elle est.
      galerie.illisible = true;
      tri = nouveau();
      galerie.contenu = [...galerie.contenu, p];
      await tri.demarrer();
      expect(ids(tri.corbeille), [p.id]);
      expect(tri.restantes, 2);
      while (tri.courante != null) {
        expect(tri.courante!.id, isNot(p.id));
        swipe(true);
      }
      expect(tri.liste, hasLength(2));
      expect(await tri.reessayer(), isTrue);
    });

    test('supprimer la photo gardée après ses copies : prévenir', () async {
      await serie([1, 1, 1]);
      tri.choisirGroupe(tri.groupe!, {'1'});
      final gardee = galerie.contenu[1];
      expect(tri.dernieresDeLeurGroupe(tri.liste), isEmpty);
      await toutSupprimer();
      for (final etape in ['corbeille', 'effacées', 'réouverture']) {
        if (etape == 'effacées') await tri.effacer(tri.corbeille);
        if (etape == 'réouverture') {
          tri = nouveau();
          await tri.demarrer();
        }
        tri.changer(gardee, supprimer: true);
        expect(ids(tri.dernieresDeLeurGroupe(tri.liste)), ['1'], reason: etape);
        tri.changer(gardee, supprimer: false);
        await pumpEventQueue();
      }
    });

    for (final tout in [true, false]) {
      for (final ailleurs in [true, false]) {
        test('après « ${tout ? 'Tout oublier' : 'Oublier'} », jamais de '
            'dernière copie suggérée, supprimée '
            '${ailleurs ? 'ailleurs' : 'ici'}', () async {
          // Douze paires identiques, puis des captures seules.
          await serie(
            [for (var i = 0; i < 60; i++) i < 24 ? i ~/ 2 : i],
            type: TypePhoto.capture,
            moment: (i) => i < 24 ? i ~/ 2 * 600 + i % 2 : i * 600,
          );
          bool copie(Photo p) {
            final n = int.parse(p.id);
            return n < 24 && n.isOdd;
          }

          // Les copies et les autres n'arrivent qu'ensuite.
          final toutes = galerie.contenu;
          galerie.contenu = [
            for (final p in toutes)
              if (int.parse(p.id) < 24 && !copie(p)) p,
          ];
          tri = nouveau();
          await tri.demarrer();
          while (tri.courante != null) {
            if (tri.question != null) {
              tri.repondre(TypePhoto.capture, Reponse.non);
            }
            swipe(true);
            await pumpEventQueue();
          }
          if (!ailleurs) {
            await toutSupprimer();
            await tri.effacer(tri.corbeille);
          }
          tout ? tri.toutOublier() : tri.oublier(TypePhoto.capture);
          await pumpEventQueue();
          if (tout && !ailleurs) {
            expect(jsonEncode(memoire.corbeille), isNot(contains('400x300')));
          }
          galerie.contenu = [
            for (final p in toutes)
              if (int.parse(p.id) >= 24 || copie(p)) p,
          ];
          tri = nouveau();
          await tri.demarrer();
          await pumpEventQueue();
          final suggerees = <Photo>[];
          while (tri.courante != null) {
            if (tri.question != null) {
              tri.repondre(TypePhoto.capture, Reponse.oui);
            }
            if (tri.suggestion != null) suggerees.add(tri.courante!);
            swipe(true);
            await pumpEventQueue();
          }
          expect(suggerees, isNotEmpty);
          expect(ids(suggerees.where(copie).toList()), isEmpty);
        });
      }
    }

    testWidgets('un appui trop rapide ne supprime pas tout un groupe', (
      t,
    ) async {
      telephone(t);
      // La première est seule dans un mois plus récent, donc montrée d'abord.
      await t.runAsync(
        () => serie([2, 1, 1, 1], moment: (i) => i == 0 ? -864000 : i),
      );
      await t.pumpWidget(application(tri));
      await images(t);
      final bouton = t.getCenter(find.text('Supprimer'));
      await t.tapAt(bouton);
      await t.pump(const Duration(milliseconds: 400));
      expect(tri.groupe, hasLength(3));
      await t.tap(find.text('Voir les 3 ensemble'));
      await t.pump();
      final tout = find.text('Supprimer les 3');
      expect(t.getRect(tout).contains(bouton), isFalse);
      await t.tapAt(bouton);
      await t.tap(tout);
      await t.pump();
      expect(tri.liste, hasLength(1));
      await t.pump(const Duration(seconds: 1));
      await t.tap(tout);
      await t.pump();
      expect(tri.liste, hasLength(4), reason: 'le geste voulu marche encore');
      await t.pumpAndSettle();
    });

    testWidgets(
      'un groupe se trie comme le reste, et s’annule photo par photo',
      (t) async {
        telephone(t);
        await t.runAsync(() => serie([1, 1, 1]));
        await t.pumpWidget(application(tri));
        await images(t);
        expect(find.text('Les 3 se valent.'), findsOneWidget);
        final ordre = ids(tri.groupe!);
        Future<void> glisser(double dx) async {
          await t.drag(find.byType(Carte), Offset(dx, 0));
          await t.pumpAndSettle();
        }

        await glisser(-200);
        expect(tri.liste, isEmpty, reason: 'rien avant le dernier choix');
        expect(find.textContaining('Photo 2 sur 3'), findsOneWidget);
        expect(find.bySemanticsLabel('Photo 1, à supprimer'), findsOneWidget);
        await glisser(200);
        expect(find.bySemanticsLabel('Photo 2, gardée'), findsOneWidget);
        await t.tap(find.text('Supprimer'));
        await t.pumpAndSettle();
        expect(ids(tri.liste), unorderedEquals([ordre[0], ordre[2]]));

        final annuler = find.text('Annuler le dernier choix');
        await t.tap(annuler);
        await t.pumpAndSettle();
        expect(tri.liste, isEmpty);
        expect(find.textContaining('Photo 3 sur 3'), findsOneWidget);
        expect(find.bySemanticsLabel('Photo 1, à supprimer'), findsOneWidget);
        await t.tap(find.byTooltip('Annuler le dernier choix'));
        await t.pumpAndSettle();
        expect(find.textContaining('Photo 2 sur 3'), findsOneWidget);
        expect(find.bySemanticsLabel('Photo 2, gardée'), findsNothing);
      },
    );

    testWidgets('chaque photo d’un groupe se glisse à gauche ou à droite', (
      t,
    ) async {
      telephone(t);
      await t.runAsync(() => serie([1, 1, 1]));
      await t.pumpWidget(application(tri));
      await images(t);
      Future<void> glisser(int numero, double dx) async {
        await t.drag(
          find.bySemanticsLabel(RegExp('^Photo $numero')),
          Offset(dx, 0),
        );
        await t.pumpAndSettle(); // le retour de la photo à sa place
      }

      await t.pump(const Duration(seconds: 1));
      final ordre = ids(tri.groupe!);
      await t.tap(find.text('Voir les 3 ensemble'));
      await images(t);
      await glisser(1, -150);
      expect(find.bySemanticsLabel('Photo 1, à supprimer'), findsOneWidget);
      // Les photos sans choix sont gardées.
      expect(find.text('Garder 2, supprimer 1'), findsOneWidget);
      expect(find.text('Supprimer les 3'), findsNothing);
      await glisser(1, 150); // on peut se raviser
      expect(find.bySemanticsLabel('Photo 1, gardée'), findsOneWidget);
      // Le geste peut commencer sur le bouton qui agrandit.
      await t.drag(
        find.byTooltip('Agrandir la photo 2'),
        const Offset(-150, 0),
      );
      await t.pumpAndSettle();
      expect(tri.liste, isEmpty, reason: 'il reste une photo à choisir');
      await glisser(3, -150);
      await t.pumpAndSettle();
      expect(ids(tri.liste), unorderedEquals(ordre.skip(1)));
      expect(tri.groupe, isNull);
      tri.annuler();
      await t.pumpAndSettle();
      expect(tri.liste, isEmpty);
      expect(tri.groupe, hasLength(3));
    });

    Future<void> grille(WidgetTester t, int n) async {
      telephone(t);
      await t.runAsync(() => serie(List.filled(n, 1)));
      await t.pumpWidget(application(tri));
      await images(t);
      await t.tap(find.text('Voir les $n ensemble'));
      await images(t);
    }

    Finder tuile(int n) => find.bySemanticsLabel(RegExp('^Photo $n'));

    testWidgets('se raviser en glissant à droite ne condamne pas les autres', (
      t,
    ) async {
      await grille(t, 4);
      await t.drag(tuile(1), const Offset(-150, 0));
      await t.pumpAndSettle();
      expect(find.text('Garder 3, supprimer 1'), findsOneWidget);
      await t.drag(tuile(1), const Offset(150, 0));
      await t.pumpAndSettle();
      expect(find.text('Garder les 4'), findsOneWidget);
      expect(find.textContaining(', supprimer'), findsNothing);
    });

    testWidgets('garder une photo puis voir ensemble : les autres restent', (
      t,
    ) async {
      telephone(t);
      await t.runAsync(() => serie([1, 1, 1, 1]));
      await t.pumpWidget(application(tri));
      await images(t);
      await t.drag(find.byType(Carte), const Offset(200, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Voir les 4 ensemble'));
      await images(t);
      expect(find.text('Garder les 4'), findsOneWidget);
    });

    testWidgets('pincer sur deux photos voisines ne choisit rien', (t) async {
      await grille(t, 2);
      final a = await t.startGesture(t.getCenter(tuile(1)), pointer: 11);
      final b = await t.startGesture(t.getCenter(tuile(2)), pointer: 12);
      for (var i = 0; i < 12; i++) {
        await a.moveBy(const Offset(-15, 0));
        await b.moveBy(const Offset(15, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await t.pumpAndSettle();
      expect(tri.liste, isEmpty);
      expect(tri.groupe, hasLength(2));
      expect(
        find.text('Supprimer les 2'),
        findsOneWidget,
        reason: 'aucun choix',
      );
      await t.drag(tuile(1), const Offset(-150, 0)); // un doigt : ça marche
      await t.pumpAndSettle();
      expect(find.text('Garder 1, supprimer 1'), findsOneWidget);
    });

    testWidgets('un geste interrompu par le téléphone ne choisit rien', (
      t,
    ) async {
      telephone(t);
      await preparer(3);
      await t.pumpWidget(application(tri));
      await images(t);
      final g = await t.startGesture(t.getCenter(find.byType(Carte)));
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(-25, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.cancel();
      await t.pumpAndSettle();
      expect(tri.liste, isEmpty);
      await t.drag(find.byType(Carte), const Offset(-150, 0));
      await t.pumpAndSettle();
      expect(tri.liste, hasLength(1));
    });

    testWidgets('petit écran et texte doublé : rien ne déborde', (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.runAsync(chargerPolices);
      await t.runAsync(() => serie([1, 1, 1, 2], floues: {0, 2}));
      await t.pumpWidget(application(tri));
      await images(t);
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(Carte)).height, greaterThan(90));
      await t.tap(find.text('Voir les 3 ensemble'));
      await images(t);
      expect(t.takeException(), isNull);
    });

    test('avis : « la plus nette » n’est pas un défaut, et rien ne départage '
        'deux images unies', () {
      Qualite q(double n, {double clarte = 120}) =>
          (points: 100, nettete: n, clarte: clarte, brule: 0);
      final sombre = donnerAvis([q(100, clarte: 20), q(82)]);
      expect(
        const Francais().avisGroupe(sombre),
        'La meilleure des 2 : l’autre est trop sombre.',
      );
      expect(const Anglais().avisGroupe(sombre), isNot(contains('sharpest')));
      expect(donnerAvis([q(0), q(0)]).remarques, everyElement(isEmpty));
    });

    test('des milliers de photos à la même date : peu de comparaisons, '
        'aucune suggestion', () async {
      await serie(
        List.filled(3000, 1),
        type: TypePhoto.capture,
        moment: (_) => 0,
      );
      expect(galerie.signees.length, lessThan(600));
      final horloge = Stopwatch()..start();
      for (var i = 0; i < 40; i++) {
        if (tri.question != null) {
          tri.repondre(TypePhoto.capture, Reponse.oui);
        }
        expect(tri.suggestion, isNull);
        swipe(true);
        await pumpEventQueue();
      }
      expect(tri.signaturesGardees, lessThanOrEqualTo(Tri.signaturesMax));
      expect(horloge.elapsed, lessThan(const Duration(seconds: 10)));
    });

    test('une image qui ne répond pas ne bloque pas l’ouverture', () async {
      galerie = GalerieMuette([
        for (final s in [0, 5])
          Photo(
            id: '$s',
            date: DateTime(2026, 1, 28, 12, 0, s),
            largeur: 400,
            hauteur: 300,
          ),
      ]);
      memoire = FausseMemoire();
      tri = nouveau();
      await tri.demarrer().timeout(const Duration(seconds: 5));
      expect((tri.etat, tri.restantes), (Etat.pret, 2));
      expect(galerie.signees, hasLength(1), reason: 'pas en double');
    });

    test('la plus nette est conseillée, jamais une copie réduite', () async {
      String? conseillee() => switch (tri.avis(tri.groupe!)!.meilleure) {
        final i? => tri.groupe![i].id,
        null => null,
      };
      await serie([1, 1, 1], floues: {0, 2});
      expect(conseillee(), '1');
      await serie([1, 1, 1]);
      expect(conseillee(), isNull, reason: 'pas d’écart clair');
      await serie([1, 1, 1], floues: {0, 2}, largeurs: [400, 200, 400]);
      expect(conseillee(), isNot('1'));
    });

    test('une capture semblable à une autre n’est jamais suggérée', () async {
      // 20 paires identiques, puis 60 captures seules, à 10 minutes d'écart.
      await serie(
        [for (var i = 0; i < 100; i++) i < 40 ? i ~/ 2 : i],
        type: TypePhoto.capture,
        moment: (i) => (i < 40 ? i ~/ 2 : i) * 600 + (i < 40 ? i % 2 * 10 : 0),
      );
      final suggerees = <int>{};
      while (tri.courante != null) {
        if (tri.question != null) {
          tri.repondre(TypePhoto.capture, Reponse.oui);
        }
        // Une par une, même devant un groupe : la deuxième devient la dernière.
        if (tri.suggestion != null) suggerees.add(int.parse(tri.courante!.id));
        swipe(true);
        await pumpEventQueue();
      }
      expect(suggerees, isNotEmpty);
      expect(suggerees.where((i) => i < 40), isEmpty);
    });

    test(
      'l’avis nomme les défauts, et une meilleure seulement si c’est clair',
      () {
        Qualite q(
          double nettete, {
          int points = 100,
          double clarte = 120,
          double brule = 0,
        }) => (points: points, nettete: nettete, clarte: clarte, brule: brule);
        var a = donnerAvis([q(10), q(15), q(6)]);
        expect(a.meilleure, 1);
        expect(a.remarques, [
          {Remarque.moinsNette},
          {Remarque.plusNette},
          {Remarque.moinsNette},
        ]);
        a = donnerAvis([q(10), q(11)]);
        expect(a.meilleure, isNull);
        expect(a.remarques, [<Remarque>{}, <Remarque>{}]);
        // Seule sans défaut, et presque aussi nette que les autres.
        a = donnerAvis([
          q(10),
          q(11, clarte: 20),
          q(12, points: 50),
          q(10, brule: .5),
        ]);
        expect(a.meilleure, 0);
        expect(a.remarques.skip(1), [
          {Remarque.sombre},
          {Remarque.plusPetite},
          {Remarque.claire},
        ]);
        // Nette mais sombre, ou claire mais floue : à la personne de choisir.
        expect(donnerAvis([q(20, clarte: 20), q(10)]).meilleure, isNull);
        // Toutes sombres : la scène l'est, ce n'est pas un défaut.
        a = donnerAvis([q(10, clarte: 20), q(15, clarte: 22)]);
        expect(a.meilleure, 1);
        expect(a.remarques.first, {Remarque.moinsNette});
      },
    );

    testWidgets(
      'l’écran compare, puis garde une photo et supprime les autres',
      (t) async {
        telephone(t);
        await t.runAsync(() => serie([1, 1, 1], floues: {0, 2}));
        await t.pumpWidget(application(tri));
        await images(t);
        expect(find.text('3 photos semblables'), findsOneWidget);
        // Une par une d'abord, avec la raison.
        expect(find.textContaining('Photo 1 sur 3'), findsOneWidget);
        await t.tap(find.bySemanticsLabel('Photo 2'));
        await t.pumpAndSettle();
        expect(
          find.text('La meilleure des 3 : c’est la plus nette.'),
          findsOneWidget,
        );
        await t.tap(find.text('Voir les 3 ensemble'));
        await images(t);
        expect(find.text('La meilleure, la plus nette'), findsOneWidget);
        expect(
          find.bySemanticsLabel(RegExp('gardée')),
          findsNothing,
          reason: 'rien de coché',
        );
        await t.tap(find.bySemanticsLabel(RegExp('^Photo 1')));
        await t.pump(const Duration(seconds: 1));
        await t.tap(find.text('Garder 1, supprimer 2'));
        await t.pump(const Duration(milliseconds: 300));
        await t.pumpAndSettle();
        expect(tri.liste, hasLength(2));
        expect(find.text('Tout est trié'), findsOneWidget);
      },
    );
  });

  group('suggestions', () {
    Future<void> apprendre({void Function()? regler}) async {
      await preparer(60, type: TypePhoto.capture, regler: regler);
      await pumpEventQueue(); // l'analyse des codes
      for (var i = 0; i < Apprentissage.choixMinimum; i++) {
        expect(tri.question, isNull);
        expect(tri.suggestion, isNull);
        swipe(true);
      }
    }

    test(
      'la question vient après 8 choix, les suggestions après un oui',
      () async {
        await apprendre();
        expect(tri.question, TypePhoto.capture);
        expect(tri.suggestion, isNull);
        tri.repondre(TypePhoto.capture, Reponse.oui);
        expect(tri.question, isNull);
        var suggerees = 0;
        while (tri.courante != null) {
          if (tri.suggestion != null) suggerees++;
          // Une suggestion seule ne marque jamais une photo.
          expect(tri.aSupprimer(tri.courante!), isFalse);
          swipe(true);
        }
        expect(suggerees, greaterThan(5));
      },
    );

    /// Trie tout et rend les photos suggérées en chemin.
    Future<Set<String>> suggereesJusquAuBout() async {
      final suggerees = <String>{};
      while (tri.courante != null) {
        if (tri.suggestion != null) suggerees.add(tri.courante!.id);
        swipe(true);
        await pumpEventQueue();
      }
      return suggerees;
    }

    test('un billet, ou une capture mal lue, n’est jamais suggéré', () async {
      await apprendre(
        regler: () {
          for (var i = 0; i < 60; i++) {
            if (i % 3 == 0) galerie.avecCode.add('$i');
            if (i % 3 == 1) galerie.sansAnalyse.add('$i');
          }
        },
      );
      tri.repondre(TypePhoto.capture, Reponse.oui);
      final suggerees = await suggereesJusquAuBout();
      expect(suggerees, isNotEmpty);
      expect({for (final id in suggerees) int.parse(id) % 3}, {2});
      expect(tri.liste, hasLength(60), reason: 'toutes montrées quand même');
    });

    test('une capture pas encore analysée n’est pas suggérée', () async {
      await apprendre(regler: () => galerie.lenteur = Completer());
      tri.repondre(TypePhoto.capture, Reponse.oui);
      expect(await suggereesJusquAuBout(), isEmpty);
    });

    test('l’analyse prend un peu d’avance et sert au redémarrage', () async {
      await apprendre();
      await pumpEventQueue();
      expect(galerie.analysees.length, lessThan(40));
      expect(galerie.analysees.toSet(), hasLength(galerie.analysees.length));
      final faites = {...galerie.analysees};
      galerie.analysees.clear();
      final suivant = nouveau();
      await suivant.demarrer();
      await pumpEventQueue();
      expect(faites.intersection(galerie.analysees.toSet()), isEmpty);

      // Retouchées depuis : à analyser de nouveau.
      galerie.contenu = [
        for (final p in galerie.contenu)
          photo(int.parse(p.id), type: TypePhoto.capture, modifiee: 9),
      ];
      galerie.analysees.clear();
      await nouveau().demarrer();
      await pumpEventQueue();
      expect(faites.intersection(galerie.analysees.toSet()), isNotEmpty);
    });

    test('seules les captures sont analysées', () async {
      await preparer(20);
      await pumpEventQueue();
      expect(galerie.analysees, isEmpty);
    });

    test('un non, ou tout garder, ne suggère rien', () async {
      await apprendre();
      tri.repondre(TypePhoto.capture, Reponse.non);
      while (tri.courante != null) {
        expect(tri.suggestion, isNull);
        swipe(true);
      }
    });

    test(
      'ce qui est appris survit à la suppression et au redémarrage',
      () async {
        await apprendre();
        tri.repondre(TypePhoto.capture, Reponse.oui);
        await toutSupprimer();
        await pumpEventQueue();
        final suivant = nouveau();
        await suivant.demarrer();
        expect(suivant.etatType(TypePhoto.capture), EtatType.actif);
        expect(suivant.comptage(TypePhoto.capture).supprimees, 8);
        suivant.oublier(TypePhoto.capture);
        expect(suivant.comptage(TypePhoto.capture).total, 0);
        expect(suivant.etatType(TypePhoto.capture), EtatType.apprend);
      },
    );

    test('« Tout oublier » efface l’appris, pas la liste à vérifier', () async {
      await apprendre();
      tri.repondre(TypePhoto.capture, Reponse.oui);
      tri.toutOublier();
      await pumpEventQueue();
      for (final t in [tri, nouveau()]) {
        if (t != tri) await t.demarrer();
        expect(t.etatType(TypePhoto.capture), EtatType.apprend);
        expect(t.comptage(TypePhoto.capture).total, 0);
        expect(t.liste, hasLength(8));
      }
      expect(jsonEncode(memoire.habitudes), isNot(contains('|')));
    });

    test('« Tout oublier » garde les choix sur une carte SD retirée', () async {
      await apprendre();
      await pumpEventQueue();
      final toutes = galerie.contenu;
      final retiree = tri.liste.first;
      galerie.contenu = [
        for (final p in toutes)
          if (p.id != retiree.id) p,
      ];
      tri = nouveau();
      await tri.demarrer();
      tri.toutOublier();
      await pumpEventQueue();
      galerie.contenu = toutes;
      final apres = nouveau();
      await apres.demarrer();
      expect(ids(apres.liste), contains(retiree.id));
    });

    test('après 90 jours, une photo disparue n’est plus identifiable, et les '
        'comptages ne changent pas', () async {
      await apprendre();
      tri.repondre(TypePhoto.capture, Reponse.oui);
      final parties = {for (final p in tri.liste) p.empreinte};
      await pumpEventQueue();
      // Effacées hors de l'application.
      galerie.contenu = [
        for (final p in galerie.contenu)
          if (!parties.contains(p.empreinte)) p,
      ];
      String ecrit() =>
          jsonEncode([memoire.choix, memoire.habitudes, memoire.corbeille]);
      Future<Tri> ouvrir(int jours) async {
        final t = Tri(
          galerie,
          memoire,
          hasard: Random(1),
          horloge: () => maintenant.add(Duration(days: jours)),
        );
        await t.demarrer();
        await pumpEventQueue();
        return t;
      }

      for (final (jours, gardees) in [(0, true), (89, true), (91, false)]) {
        final t = await ouvrir(jours);
        expect(parties.any(ecrit().contains), gardees, reason: '$jours j');
        expect(t.comptage(TypePhoto.capture).supprimees, 8);
        expect(t.etatType(TypePhoto.capture), EtatType.actif);
      }
    });

    test('un accès partiel ne fait pas oublier les autres photos', () async {
      await apprendre();
      final triees = {for (final p in tri.liste) p.empreinte};
      await pumpEventQueue();
      final toutes = galerie.contenu;
      galerie
        ..droit = Acces.partiel
        ..contenu = [toutes.last];
      for (final jours in [0, 200]) {
        await Tri(
          galerie,
          memoire,
          horloge: () => maintenant.add(Duration(days: jours)),
        ).demarrer();
      }
      await pumpEventQueue();
      expect(memoire.choix.keys.toSet(), containsAll(triees));
    });

    test('garder une photo suggérée se voit dans le comptage', () async {
      await apprendre();
      tri.repondre(TypePhoto.capture, Reponse.oui);
      while (tri.suggestion == null) {
        swipe(true);
      }
      final avant = tri.comptage(TypePhoto.capture);
      swipe(false);
      final apres = tri.comptage(TypePhoto.capture);
      expect(apres.gardees, avant.gardees + 1);
      expect(apres.supprimees, avant.supprimees);
    });

    test('annuler ou garder en relecture corrige le comptage', () async {
      await apprendre();
      tri.annuler();
      expect(tri.comptage(TypePhoto.capture).total, 7);
      tri.changer(tri.liste.first, supprimer: false);
      expect(tri.comptage(TypePhoto.capture).gardees, 1);
    });
  });

  group('suggestions par l’image', () {
    /// Une photo sur quatre montre le sujet que la personne écarte.
    bool ecartee(String id) => int.parse(id) % 4 == 0;

    Future<void> galerieVariee(int nombre, {void Function()? regler}) async {
      final r = Random(5);
      await preparer(
        nombre,
        regler: () {
          for (var i = 0; i < nombre; i++) {
            galerie.regards['$i'] = regard(i % 4, r);
          }
          regler?.call();
        },
      );
      await pumpEventQueue();
    }

    /// Trie [n] photos selon le goût ; rend les photos suggérées en chemin.
    Future<Set<String>> trier(int n) async {
      final suggerees = <String>{};
      for (var i = 0; i < n && tri.courante != null; i++) {
        final id = tri.courante!.id;
        if (tri.suggestion != null) {
          expect(tri.suggestion, isA<Ressemblance>());
          suggerees.add(id);
        }
        swipe(ecartee(id));
        await pumpEventQueue();
      }
      return suggerees;
    }

    Future<void> jusquALaQuestion() async {
      while (tri.question == null) {
        expect(tri.suggestion, isNull);
        expect(await trier(1), isEmpty);
      }
      expect(tri.question, TypePhoto.autre);
    }

    test('la question attend les preuves, puis les suggestions sont '
        'justes', () async {
      await galerieVariee(400);
      await jusquALaQuestion();
      tri.repondre(TypePhoto.autre, Reponse.oui);
      await pumpEventQueue();
      final suggerees = await trier(150);
      expect(suggerees.length, greaterThan(15));
      expect(suggerees.where((id) => !ecartee(id)), isEmpty);
      expect(galerie.demandes, isEmpty, reason: 'rien ne part tout seul');
    });

    test('visage, favori, code, image illisible : jamais suggérés', () async {
      final r = Random(6);
      await galerieVariee(
        400,
        regler: () {
          for (var i = 0; i < 400; i += 20) {
            galerie.regards['$i'] = regard(0, r, visage: true);
            galerie.avecCode.add('${i + 4}');
            galerie.regards.remove('${i + 8}');
          }
          galerie.contenu = [
            for (final p in galerie.contenu)
              int.parse(p.id) % 20 == 12
                  ? Photo(
                      id: p.id,
                      date: p.date,
                      largeur: p.largeur,
                      hauteur: p.hauteur,
                      favori: true,
                    )
                  : p,
          ];
        },
      );
      await jusquALaQuestion();
      tri.repondre(TypePhoto.autre, Reponse.oui);
      await pumpEventQueue();
      final suggerees = await trier(400);
      expect(suggerees, isNotEmpty);
      expect({for (final id in suggerees) int.parse(id) % 20}, {16});
    });

    test('un non arrête aussi l’analyse des images', () async {
      await galerieVariee(300);
      await jusquALaQuestion();
      tri.repondre(TypePhoto.autre, Reponse.non);
      await pumpEventQueue();
      galerie.regardees.clear();
      expect(await trier(60), isEmpty);
      expect(galerie.regardees, isEmpty);
    });

    test(
      'l’analyse prend un peu d’avance, sans lire toute la galerie',
      () async {
        await galerieVariee(1500);
        expect(galerie.regardees.length, lessThan(10), reason: 'le paquet');
        await jusquALaQuestion();
        tri.repondre(TypePhoto.autre, Reponse.oui);
        await pumpEventQueue(times: 2000);
        final lues = galerie.regardees.length;
        expect(lues, lessThan(400));

        // À la demande, toute la galerie.
        tri.chercherPartout(true);
        while (tri.recherche.vues < tri.recherche.total) {
          await pumpEventQueue(times: 500);
        }
        await pumpEventQueue(times: 5000);
        final trouvees = tri.suggestionsTrouvees;
        expect(trouvees.length, greaterThan(200));
        expect(trouvees.keys.where((p) => !ecartee(p.id)), isEmpty);
        expect(tri.liste.where((p) => trouvees.containsKey(p)), isEmpty);
        expect(galerie.regardees.toSet(), hasLength(galerie.regardees.length));

        // Mettre dans la liste n'apprend rien et se défait.
        final p = trouvees.keys.last;
        final avant = tri.comptage(TypePhoto.autre).total;
        final reste = tri.restantes;
        expect(tri.mettreDansLaListe(p), isTrue);
        expect(tri.mettreDansLaListe(p), isFalse);
        expect((tri.aSupprimer(p), tri.restantes), (true, reste - 1));
        tri.sortirDeLaListe(p);
        expect((tri.aSupprimer(p), tri.restantes), (false, reste));
        expect(tri.comptage(TypePhoto.autre).total, avant);
        tri.mettreDansLaListe(p);
        tri.annuler();
        expect((tri.aSupprimer(p), tri.courante!.id), (false, p.id));
      },
    );

    test('annuler, changer d’avis et l’ouverture suivante', () async {
      await galerieVariee(200);
      await trier(30);
      expect(tri.comptage(TypePhoto.autre).total, 30);
      tri.annuler();
      expect(tri.comptage(TypePhoto.autre).total, 29);
      final ecartees = tri.comptage(TypePhoto.autre).supprimees;
      tri.changer(tri.liste.first, supprimer: false);
      expect(tri.comptage(TypePhoto.autre).supprimees, ecartees - 1);
      await pumpEventQueue();
      final deja = {...galerie.regardees};
      galerie.regardees.clear();
      final suivant = nouveau();
      await suivant.demarrer();
      await pumpEventQueue();
      expect(suivant.comptage(TypePhoto.autre).total, 29);
      expect(suivant.comptage(TypePhoto.autre).supprimees, ecartees - 1);
      expect(deja.intersection(galerie.regardees.toSet()), isEmpty);
    });

    test('un choix plus rapide que l’analyse est appris ensuite', () async {
      await preparer(30);
      final r = Random(5);
      for (var i = 0; i < 30; i++) {
        galerie.regards['$i'] = regard(i % 4, r);
      }
      tri = nouveau();
      await tri.demarrer();
      final a = swipe(true);
      swipe(false);
      tri.changer(
        galerie.contenu.firstWhere((p) => p.id == a),
        supprimer: false,
      );
      await pumpEventQueue();
      final c = tri.comptage(TypePhoto.autre);
      expect((c.gardees, c.supprimees), (2, 0));
    });

    test('« Tout oublier » efface goûts et résumés du téléphone', () async {
      await galerieVariee(200);
      await trier(30);
      tri.toutOublier();
      await pumpEventQueue();
      expect(tri.comptage(TypePhoto.autre).total, 0);
      expect(jsonEncode(memoire.gouts), isNot(contains('|')));
      // Seules les photos à l'écran sont regardées de nouveau.
      expect((memoire.regards! as Map).length, lessThan(10));
    });

    test(
      '« Tout oublier » efface aussi les résumés quand tout est trié',
      () async {
        await galerieVariee(30);
        await trier(30);
        await pumpEventQueue();
        expect(tri.courante, isNull);
        expect(memoire.regards! as Map, isNotEmpty);
        tri.toutOublier();
        await pumpEventQueue();
        expect(memoire.regards! as Map, isEmpty);
        expect(memoire.codes ?? {}, isEmpty);
      },
    );

    test('le résumé d’une photo partie s’efface à l’ouverture suivante, même '
        'si tout est trié', () async {
      await galerieVariee(30);
      await trier(30);
      await pumpEventQueue();
      final partie = galerie.contenu.first;
      expect((memoire.regards! as Map).keys, contains(partie.version));
      galerie.contenu = galerie.contenu.skip(1).toList();
      await nouveau().demarrer();
      await pumpEventQueue();
      expect((memoire.regards! as Map).keys, isNot(contains(partie.version)));
      expect(memoire.regards! as Map, isNotEmpty);
    });

    test('90 jours après, plus rien ne relie un goût à sa photo', () async {
      await galerieVariee(200);
      await trier(30);
      await pumpEventQueue();
      final triees = {...ids(tri.liste), ...ids(tri.gardees)};
      galerie.contenu = [
        for (final p in galerie.contenu)
          if (!triees.contains(p.id)) p,
      ];
      await (tri = nouveau()).demarrer();
      await pumpEventQueue();
      final plusTard = Tri(
        galerie,
        memoire,
        hasard: Random(1),
        horloge: () => maintenant.add(Tri.conservation),
      );
      await plusTard.demarrer();
      await pumpEventQueue();
      expect(plusTard.comptage(TypePhoto.autre).total, 30);
      expect(jsonEncode(memoire.gouts), isNot(contains('|')));
    });

    test(
      'sans modèle d’image, le tri marche et l’application le dit',
      () async {
        await preparer(60);
        await pumpEventQueue();
        for (var i = 0; i < 20; i++) {
          swipe(true);
          await pumpEventQueue();
        }
        expect(tri.imagesIllisibles, isTrue);
        expect(tri.question, isNull);
        expect(tri.liste, hasLength(20));
      },
    );

    testWidgets('L conseil de la suggestion, une seule fois', (t) async {
      telephone(t);
      await t.runAsync(() async {
        await galerieVariee(400);
        await jusquALaQuestion();
        tri.repondre(TypePhoto.autre, Reponse.oui);
        await pumpEventQueue();
      });
      final conseils = Conseils();
      for (final c in Conseil.values) { if (c != Conseil.suggestion) await conseils.noter(c); }
      await t.pumpWidget(Application(tri, Videos(tri, Tri(FausseGalerie([], Media.video), FausseMemoire())), Langue()..choisir('fr'), conseils));
      await images(t);
      var fois = 0, suggestions = 0;
      for (var k = 0; k < 40; k++) {
        if (tri.suggestion != null) suggestions++;
        final vu = find.textContaining('Elle ressemble à ce que vous écartez').evaluate().isNotEmpty;
        if (vu) { fois++; expect(tri.suggestion, isNotNull); }
        final id = tri.courante!.id;
        await t.tap(find.text(ecartee(id) ? 'Supprimer' : 'Garder'));
        await images(t);
        await t.pump(const Duration(milliseconds: 300));
      }
      print('L suggestions=$suggestions conseil affiche $fois fois ${t.takeException()}');
    });

    test('J deux semblables ressemblant au gout : jamais proposees', () async {
      final r = Random(5);
      await preparer(1200, regler: () {
        for (var i = 0; i < 1200; i++) { galerie.regards['$i'] = regard(i % 4, r); }
        // les 900 a 911 multiples de 4 ont une jumelle a 10 s
        galerie.contenu = [
          for (final p in galerie.contenu)
            if (int.parse(p.id) >= 900 && int.parse(p.id) % 4 == 1)
              Photo(id: p.id, date: DateTime(2026, 1, 28, 12).subtract(Duration(hours: int.parse(p.id) - 1, seconds: 10)), largeur: 400, hauteur: 300, type: TypePhoto.autre)
            else p,
        ];
        for (var i = 900; i < 1200; i += 4) {
          galerie.images['$i'] = image(i);
          galerie.images['${i + 1}'] = image(i);
          galerie.regards['${i + 1}'] = galerie.regards['$i']!;
        }
      });
      await pumpEventQueue();
      await jusquALaQuestion();
      tri.repondre(TypePhoto.autre, Reponse.oui);
      tri.chercherPartout(true);
      while (tri.recherche.vues < tri.recherche.total) { await pumpEventQueue(times: 500); }
      await pumpEventQueue(times: 5000);
      final t = {for (final p in tri.suggestionsTrouvees.keys) int.parse(p.id)};
      print('J trouvees=${t.length} dont jumelles=${t.where((i) => i >= 900).length}');
    });

    for (final n in [3000, 10000]) {
      test('K duree de l ecran des suggestions, $n photos', () async {
        final r = Random(5);
        await preparer(n, regler: () {
          for (var i = 0; i < n; i++) { galerie.regards['$i'] = regard(i % 4, r); }
        });
        await pumpEventQueue();
        await jusquALaQuestion();
        tri.repondre(TypePhoto.autre, Reponse.oui);
        for (var k = 0; k < 900 && n > 3000; k++) { swipe(ecartee(tri.courante!.id)); await pumpEventQueue(); }
        tri.chercherPartout(true);
        final c = Stopwatch()..start();
        while (tri.recherche.vues < tri.recherche.total) { await pumpEventQueue(times: 500); }
        await pumpEventQueue(times: 3000);
        print('K $n analyse=${c.elapsedMilliseconds} ms');
        c.reset();
        final m = tri.suggestionsTrouvees;
        print('K $n exemples=${tri.comptage(TypePhoto.autre).total} trouvees=${m.length} une mise a jour=${c.elapsedMilliseconds} ms');
      }, timeout: const Timeout(Duration(minutes: 4)));
    }
  });
}
