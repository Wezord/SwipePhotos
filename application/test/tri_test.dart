import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/main.dart';
import 'package:swipe_photos/memoire.dart';
import 'package:swipe_photos/tri.dart';

Photo photo(int i, {int largeur = 400}) => Photo(
      id: '$i',
      date: DateTime(2026, 1, 28 - i),
      largeur: largeur,
      hauteur: 300,
    );

class FausseGalerie implements Galerie {
  FausseGalerie(int nombre) : contenu = [for (var i = 0; i < nombre; i++) photo(i)];

  List<Photo> contenu;
  Acces droit = Acces.complet;
  bool accepte = true;
  bool plante = false;
  Set<String> recalcitrantes = {};
  final demandes = <int>[];

  @override
  Future<Acces> acces() async => droit;
  @override
  Future<Acces> demanderAcces() async => droit;
  @override
  Future<void> choisirPhotos() async {}
  @override
  Future<void> ouvrirReglages() async {}
  @override
  Future<List<Photo>> photos() async => [...contenu];
  @override
  Future<int> poids(Photo photo) async => 2000000;
  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) async => null;
  @override
  Future<bool> existe(Photo photo) async =>
      contenu.any((p) => p.id == photo.id);
  @override
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot) async {
    demandes.add(lot.length);
    if (plante) throw StateError('panne');
    if (!accepte) return {};
    final ids = lot.map((p) => p.id).toSet();
    contenu = [
      for (final p in contenu)
        if (!ids.contains(p.id) || recalcitrantes.contains(p.id)) p,
    ];
    return ids;
  }
}

class FausseMemoire implements Memoire {
  Map<String, bool> choix = {};
  @override
  Future<Map<String, bool>> lire() async => {...choix};
  @override
  Future<void> ecrire(Map<String, bool> c) async => choix = c;
}

List<String> ids(Iterable<Photo> l) => [for (final p in l) p.id];

void main() {
  late FausseGalerie galerie;
  late FausseMemoire memoire;
  late Tri tri;

  Future<void> preparer(int nombre) async {
    galerie = FausseGalerie(nombre);
    memoire = FausseMemoire();
    tri = Tri(galerie, memoire);
    await tri.demarrer();
  }

  test('un swipe ne supprime rien, il remplit la liste', () async {
    await preparer(3);
    tri.choisir(supprimer: true);
    tri.choisir(supprimer: false);
    expect(ids(tri.liste), ['0']);
    expect(tri.courante!.id, '2');
    expect(galerie.contenu, hasLength(3));
    expect(galerie.demandes, isEmpty);
  });

  test('la liste part en une seule demande, les autres photos restent',
      () async {
    await preparer(4);
    for (final s in [true, false, true]) {
      tri.choisir(supprimer: s);
    }
    final bilan = await tri.supprimerLaListe();
    expect(bilan.resultat, Resultat.supprime);
    expect(bilan.nombre, 2);
    expect(bilan.octets, 4000000);
    expect(galerie.demandes, [2]);
    expect(ids(galerie.contenu), ['1', '3']);
    expect(tri.liste, isEmpty);
    expect(tri.peutAnnuler, isFalse);
  });

  test('un refus ou une panne laisse la liste intacte', () async {
    await preparer(2);
    tri.choisir(supprimer: true);
    galerie.accepte = false;
    expect((await tri.supprimerLaListe()).resultat, Resultat.refuse);
    galerie.plante = true;
    expect((await tri.supprimerLaListe()).resultat, Resultat.erreur);
    expect(ids(tri.liste), ['0']);
    expect(tri.occupe, isFalse);
    expect(tri.peutAnnuler, isTrue);
  });

  test('une photo encore présente n’est pas annoncée supprimée', () async {
    await preparer(3);
    tri.choisir(supprimer: true);
    tri.choisir(supprimer: true);
    galerie.recalcitrantes = {'1'};
    final bilan = await tri.supprimerLaListe();
    expect(bilan.resultat, Resultat.partiel);
    expect(bilan.nombre, 1);
    expect(ids(tri.liste), ['1']);
  });

  test('une photo effacée ailleurs n’est pas demandée au système', () async {
    await preparer(2);
    tri.choisir(supprimer: true);
    galerie.contenu = [];
    expect((await tri.supprimerLaListe()).resultat, Resultat.rienASupprimer);
    expect(galerie.demandes, isEmpty);
  });

  test('un très gros lot est découpé', () async {
    await preparer(Tri.tailleLot + 1);
    while (tri.courante != null) {
      tri.choisir(supprimer: true);
    }
    expect((await tri.supprimerLaListe()).nombre, Tri.tailleLot + 1);
    expect(galerie.demandes, [Tri.tailleLot, 1]);
  });

  test('annuler remet la photo devant, même après « Passer »', () async {
    await preparer(3);
    tri.choisir(supprimer: true);
    tri.passer();
    expect(tri.courante!.id, '2');
    tri.annuler();
    expect(tri.courante!.id, '1');
    tri.annuler();
    expect(tri.courante!.id, '0');
    expect(tri.liste, isEmpty);
    expect(tri.restantes, 3);
    expect(tri.peutAnnuler, isFalse);
  });

  test('garder pendant la relecture protège la photo', () async {
    await preparer(3);
    tri.choisir(supprimer: true);
    tri.choisir(supprimer: true);
    tri.changer(photo(0), supprimer: false);
    await tri.supprimerLaListe();
    expect(ids(galerie.contenu), ['0', '2']);
  });

  test('les choix sont retrouvés au prochain lancement', () async {
    await preparer(3);
    tri.choisir(supprimer: true);
    tri.choisir(supprimer: false);
    await pumpEventQueue();
    final suivant = Tri(galerie, memoire);
    await suivant.demarrer();
    expect(ids(suivant.liste), ['0']);
    expect(suivant.courante!.id, '2');
  });

  test('un identifiant réattribué à une autre photo est ignoré', () async {
    await preparer(1);
    tri.choisir(supprimer: true);
    await pumpEventQueue();
    galerie.contenu = [photo(0, largeur: 999)];
    final suivant = Tri(galerie, memoire);
    await suivant.demarrer();
    expect(suivant.liste, isEmpty);
    expect(suivant.courante!.id, '0');
  });

  test('seuil du geste', () {
    expect(sensDuGeste(-96, 0), -1);
    expect(sensDuGeste(96, 0), 1);
    expect(sensDuGeste(-60, 0), 0);
    expect(sensDuGeste(-60, -900), -1);
    expect(sensDuGeste(-60, 900), 0); // retour rapide vers le centre
    expect(sensDuGeste(20, 2000), 0);
  });

  testWidgets('parcours complet : glisser, vérifier, supprimer', (t) async {
    await preparer(3);
    await t.pumpWidget(Application(tri));
    await t.pumpAndSettle();
    await t.drag(find.byType(Carte), const Offset(-200, 0));
    await t.pumpAndSettle();
    await t.drag(find.byType(Carte), const Offset(200, 0));
    await t.pumpAndSettle();
    expect(ids(tri.liste), ['0']);
    await t.tap(find.text('Vérifier'));
    await t.pumpAndSettle();
    expect(find.text('1 photo à supprimer'), findsOneWidget);
    expect(ids(galerie.contenu), ['0', '1', '2']);
    await t.tap(find.textContaining('Supprimer 1 photo'));
    await t.pumpAndSettle();
    expect(find.text('Environ 2,0\u00a0Mo dans la corbeille'), findsOneWidget);
    expect(ids(galerie.contenu), ['1', '2']);
  });

  testWidgets('accès refusé : un écran utile, puis reprise', (t) async {
    galerie = FausseGalerie(1)..droit = Acces.refuse;
    tri = Tri(galerie, FausseMemoire());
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
