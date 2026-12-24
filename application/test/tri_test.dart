import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/apprentissage.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/main.dart';
import 'package:swipe_photos/memoire.dart';
import 'package:swipe_photos/tri.dart';

final maintenant = DateTime(2026, 6, 1);

Photo photo(int i, {int largeur = 400, TypePhoto type = TypePhoto.autre}) =>
    Photo(
      id: '$i',
      date: DateTime(2026, 1, 28, 12).subtract(Duration(hours: i)),
      largeur: largeur,
      hauteur: 300,
      type: type,
    );

class FausseGalerie implements Galerie {
  FausseGalerie(this.contenu);

  List<Photo> contenu;
  Acces droit = Acces.complet;
  bool accepte = true;
  bool plante = false;
  bool verificationPlante = false;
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

  @override
  Future<int> poids(Photo photo) async => 2000000;
  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) async => null;
  @override
  Future<bool> intacte(Photo photo) async =>
      !orphelines.contains(photo.id) &&
      contenu.any((p) => p.empreinte == photo.empreinte);
  @override
  Future<bool> partie(Photo photo) async {
    if (verificationPlante) throw StateError('vérification');
    return !contenu.any((p) => p.id == photo.id);
  }

  @override
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot) async {
    demandes.add(ids(lot));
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
  Future<bool> dansLaCorbeille(Photo photo) async =>
      corbeille.any((p) => p.empreinte == photo.empreinte);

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

class FausseMemoire implements Memoire {
  Map<String, bool> choix = {};
  Object? habitudes;
  Object? corbeille;
  @override
  Future<Object?> lireCorbeille() async => corbeille;
  @override
  Future<void> ecrireCorbeille(Object c) async => corbeille = c;
  @override
  Future<Map<String, bool>> lire() async => {...choix};
  @override
  Future<void> ecrire(Map<String, bool> c) async => choix = c;
  @override
  Future<Object?> lireHabitudes() async => habitudes;
  @override
  Future<void> ecrireHabitudes(Object h) async => habitudes = h;
}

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

  Future<void> preparer(int nombre, {TypePhoto type = TypePhoto.autre}) async {
    galerie = FausseGalerie([
      for (var i = 0; i < nombre; i++) photo(i, type: type),
    ]);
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
        expect(await tri.effacer(tri.corbeille), 0);
        expect((tri.corbeille.length, tri.octetsLiberes), (2, 0));
        galerie.accepte = true;
        await pumpEventQueue();
        final suivant = nouveau(); // la corbeille survit au redémarrage
        await suivant.demarrer();
        expect(await suivant.effacer(suivant.corbeille), 2);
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

    test('seule une photo de la corbeille peut être effacée', () async {
      await preparer(2);
      swipe(true);
      expect(await tri.effacer(tri.liste), 0);
      expect(galerie.effacees, isEmpty);
    });
  });

  group('suggestions', () {
    Future<void> apprendre() async {
      await preparer(60, type: TypePhoto.capture);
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

  test('seuil du geste', () {
    expect(sensDuGeste(-96, 0), -1);
    expect(sensDuGeste(96, 0), 1);
    expect(sensDuGeste(-60, 0), 0);
    expect(sensDuGeste(-60, -900), -1);
    expect(sensDuGeste(-60, 900), 0);
    expect(sensDuGeste(-120, 900), 0); // retour rapide vers le centre
    expect(sensDuGeste(20, 2000), 0);
  });

  testWidgets('parcours complet : glisser, vérifier, supprimer', (t) async {
    await preparer(3);
    telephone(t);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    final a = tri.courante!.id;
    await t.drag(find.byType(Carte), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.drag(find.byType(Carte), const Offset(200, 0));
    await t.pumpAndSettle();
    expect(ids(tri.liste), [a]);
    await t.tap(find.text('Vérifier'));
    await t.pumpAndSettle();
    expect(find.text('1 photo à supprimer'), findsOneWidget);
    expect(galerie.contenu, hasLength(3));
    await t.tap(find.textContaining('Supprimer 1 photo'));
    await t.pumpAndSettle();
    expect(find.text('Environ 2,0\u00a0Mo dans la corbeille'), findsOneWidget);
    expect(ids(galerie.contenu), isNot(contains(a)));
  });

  testWidgets('il faut avoir vu toute la liste avant de supprimer', (t) async {
    await preparer(20);
    while (tri.courante != null) {
      swipe(true);
    }
    telephone(t);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    await t.tap(find.text('Vérifier et supprimer'));
    await t.pumpAndSettle();
    expect(find.textContaining('Supprimer 20 photos'), findsNothing);
    for (var i = 0; i < 30; i++) {
      if (find.text('Voir la suite').evaluate().isEmpty) break;
      await t.tap(find.text('Voir la suite'));
      await t.pumpAndSettle();
    }
    expect(galerie.demandes, isEmpty);
    await t.tap(find.textContaining('Supprimer 20 photos'));
    await t.pumpAndSettle();
    expect(galerie.demandes.single, hasLength(20));
    await t.tap(find.text('Voir la corbeille ou reprendre une photo'));
    await t.pumpAndSettle();
    expect(find.text('20 photos dans la corbeille'), findsOneWidget);
    expect(find.textContaining('Supprimer définitivement'), findsNothing);
  });

  testWidgets('« Passer » pendant le départ d’une carte', (t) async {
    await preparer(4);
    telephone(t);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    final a = tri.courante!.id;
    await t.tap(find.text('Supprimer'));
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('Passer'));
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('Vérifier'));
    await t.pumpAndSettle();
    expect(ids(tri.liste), [a]);
    expect(find.text('1 photo à supprimer'), findsOneWidget);
  });

  testWidgets('retour Android ou fermeture : rien ne part, rien ne se perd', (
    t,
  ) async {
    await preparer(4);
    telephone(t);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    final a = tri.courante!.id;
    await t.tap(find.text('Supprimer'));
    await t.pumpAndSettle();
    await t.tap(find.text('Vérifier'));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute(); // de la relecture au tri
    await t.pumpAndSettle();
    expect(find.byType(Carte), findsOneWidget);
    await t.binding.handlePopRoute(); // sort de l'application
    await t.pumpAndSettle();
    expect(galerie.demandes, isEmpty);
    final suivant = nouveau();
    await suivant.demarrer();
    expect(ids(suivant.liste), [a]);
  });

  testWidgets('la question s’affiche, puis la suggestion et sa raison', (
    t,
  ) async {
    await preparer(40, type: TypePhoto.capture);
    telephone(t);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await t.tap(find.text('Supprimer'));
      await t.pumpAndSettle();
    }
    // Un geste pendant la question ne trie rien et ne la ferme pas.
    final nombre = tri.liste.length;
    await t.dragFrom(const Offset(300, 100), const Offset(-250, 0));
    await t.pumpAndSettle();
    expect(tri.liste, hasLength(nombre));
    await t.tap(find.text('Oui, me les signaler'));
    await t.pumpAndSettle();
    while (tri.suggestion == null) {
      await t.tap(find.text('Supprimer'));
      await t.pumpAndSettle();
    }
    expect(find.textContaining('Suggestion : supprimer.'), findsOneWidget);
    await t.tap(find.text('Corriger'));
    await t.pumpAndSettle();
    expect(find.text('Oublier ces choix'), findsOneWidget);
  });

  testWidgets('accès refusé : un écran utile, puis reprise', (t) async {
    galerie = FausseGalerie([photo(0)])..droit = Acces.refuse;
    memoire = FausseMemoire();
    tri = nouveau();
    telephone(t);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    await t.tap(find.text('Commencer'));
    await t.pumpAndSettle();
    expect(find.text('Ouvrir les réglages'), findsOneWidget);
    galerie.droit = Acces.complet;
    await tri.verifierAcces();
    await t.pumpAndSettle();
    expect(find.byType(Carte), findsOneWidget);
  });
}
