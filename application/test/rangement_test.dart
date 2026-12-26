import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/rangement.dart';
import 'package:swipe_photos/tri.dart';

import 'langue_test.dart' show chargerPolices;
import 'tri_test.dart';

const vacances = 'Pictures/Vacances/';
const famille = 'Pictures/Famille/';

void main() {
  late FausseGalerie galerie;
  late FausseMemoire memoire;
  late Tri tri;
  late Rangement rangement;

  Future<void> ouvrir() async {
    tri = Tri(galerie, memoire, hasard: Random(1), horloge: () => maintenant);
    await tri.demarrer();
    rangement = Rangement(tri);
  }

  setUpAll(chargerPolices);
  setUp(() async {
    galerie = FausseGalerie([
      for (var i = 0; i < 4; i++) range(photo(i), 'DCIM/Camera/'),
      range(photo(4), vacances),
      range(photo(5), famille),
      range(photo(6), 'Android/media/com.whatsapp/WhatsApp/Images/'),
    ]);
    memoire = FausseMemoire();
    await ouvrir();
  });

  test('les dossiers proposés sont ceux où Android accepte des images', () {
    expect(
      [for (final d in rangement.dossiers) (d.nom, d.nombre, d.derniere?.id)],
      unorderedEquals([
        ('Camera', 4, '0'),
        ('Vacances', 1, '4'),
        ('Famille', 1, '5'),
      ]),
    );
  });

  test(
    'rien ne bouge avant la confirmation, puis seulement la liste',
    () async {
      expect(ids(rangement.aVoir(vacances)), ['0', '1', '2', '3', '5']);
      final [a, b, ...] = rangement.aVoir(vacances);
      rangement.choisir(vacances, a, deplacer: true);
      rangement.choisir(vacances, b, deplacer: false);
      expect(galerie.deplacements, isEmpty);
      expect(ids(rangement.liste(vacances)), ['0']);

      final faites = await rangement.deplacer(
        vacances,
        rangement.liste(vacances),
      );
      expect(ids(faites), ['0']);
      expect(galerie.deplacements.single.$1, vacances);
      expect(galerie.deplacements.single.$2, ['0']);
      expect(rangement.liste(vacances), isEmpty);
      expect(ids(rangement.aVoir(vacances)), ['2', '3', '5']);
      // Laissée pour ce dossier, elle est proposée pour un autre.
      expect(ids(rangement.aVoir(famille)), contains('1'));
      // Le tri n'en sait rien : ni choix, ni corbeille, ni habitude.
      expect(tri.restantes, 7);
      expect(tri.liste, isEmpty);
      expect(galerie.demandes, isEmpty);
      expect(tri.toutes.firstWhere((p) => p.id == '0').dossier, vacances);
    },
  );

  test('refus ou panne : la liste reste intacte', () async {
    for (final p in rangement.aVoir(vacances).take(2)) {
      rangement.choisir(vacances, p, deplacer: true);
    }
    galerie.accepte = false;
    expect(
      await rangement.deplacer(vacances, rangement.liste(vacances)),
      isEmpty,
    );
    galerie
      ..accepte = true
      ..plante = true;
    expect(
      await rangement.deplacer(vacances, rangement.liste(vacances)),
      isEmpty,
    );
    expect(ids(rangement.liste(vacances)), ['0', '1']);
    expect(rangement.occupe, isFalse);
  });

  test('panne en route : ce qui est parti est dit déplacé', () async {
    for (final p in rangement.aVoir(vacances).take(2)) {
      rangement.choisir(vacances, p, deplacer: true);
    }
    galerie
      ..plante = true
      ..partiesAvantLaPanne = {'0'};
    final faites = await rangement.deplacer(
      vacances,
      rangement.liste(vacances),
    );
    expect(ids(faites), ['0']);
    expect(ids(rangement.liste(vacances)), ['1']);
  });

  test('fermée pendant un déplacement : le choix fait est oublié', () async {
    for (final p in rangement.aVoir(vacances).take(2)) {
      rangement.choisir(vacances, p, deplacer: true);
    }
    await pumpEventQueue();
    galerie.contenu = [
      for (final p in galerie.contenu) p.id == '0' ? range(p, vacances) : p,
    ];
    await ouvrir();
    await pumpEventQueue();
    final [reste] = rangement.liste(vacances);
    expect(reste.id, '1');
    expect(memoire.rangement, {
      vacances: {reste.empreinte: true},
    });
  });

  test('panne, puis galerie illisible : rien n’est affirmé', () async {
    rangement.choisir(
      vacances,
      rangement.aVoir(vacances).first,
      deplacer: true,
    );
    galerie
      ..plante = true
      ..galerieIllisible = true;
    expect(
      await rangement.deplacer(vacances, rangement.liste(vacances)),
      isEmpty,
    );
    expect(rangement.incertain, isTrue);
  });

  test('une photo que le téléphone refuse reste dans la liste', () async {
    for (final p in rangement.aVoir(vacances).take(2)) {
      rangement.choisir(vacances, p, deplacer: true);
    }
    galerie.recalcitrantes = {'1'};
    final faites = await rangement.deplacer(
      vacances,
      rangement.liste(vacances),
    );
    expect(ids(faites), ['0']);
    expect(ids(rangement.liste(vacances)), ['1']);
  });

  test('une photo rangée peut ensuite être supprimée', () async {
    rangement.choisir(
      vacances,
      rangement.aVoir(vacances).first,
      deplacer: true,
    );
    await rangement.deplacer(vacances, rangement.liste(vacances));
    while (tri.courante != null) {
      final p = tri.courante!;
      tri.choisir(p, supprimer: p.id == '0');
    }
    expect((await tri.supprimer(tri.liste)).nombre, 1);
    expect(ids(galerie.corbeille), ['0']);
  });

  test('une photo écartée n’est pas à ranger', () {
    final p = tri.toutes.first;
    rangement.choisir(vacances, p, deplacer: true);
    tri.mettreDansLaListe(p);
    expect(rangement.liste(vacances), isEmpty);
    expect(ids(rangement.aVoir(vacances)), isNot(contains(p.id)));
  });

  test('annuler sans limite, même après une fermeture', () async {
    for (final p in rangement.aVoir(vacances).take(3)) {
      rangement.choisir(vacances, p, deplacer: p.id != '1');
    }
    await pumpEventQueue();
    await ouvrir();
    expect(ids(rangement.liste(vacances)), ['0', '2']);
    expect(rangement.annuler(vacances)!.id, '2');
    expect(rangement.annuler(vacances)!.id, '1');
    expect(rangement.annuler(vacances)!.id, '0');
    expect(rangement.annuler(vacances), isNull);
    expect(rangement.aVoir(vacances), hasLength(5));
  });

  test('90 jours après, une photo disparue ne laisse plus de trace', () async {
    final p = rangement.aVoir(vacances).first;
    rangement.choisir(vacances, p, deplacer: true);
    await pumpEventQueue();
    final gardee = contains(p.empreinte);

    /// Ouvre l'application, sans aller à l'écran « Ranger ».
    Future<String> apres(Duration duree) async {
      await Tri(
        galerie,
        memoire,
        hasard: Random(1),
        horloge: () => maintenant.add(duree),
      ).demarrer();
      await pumpEventQueue();
      return jsonEncode(memoire.rangement);
    }

    galerie.contenu = galerie.contenu.skip(1).toList();
    expect(await apres(Duration.zero), gardee);
    expect(
      await apres(Tri.conservation - const Duration(days: 1)),
      gardee,
      reason: 'une carte SD peut revenir',
    );
    galerie.droit = Acces.partiel;
    expect(
      await apres(Tri.conservation * 2),
      gardee,
      reason: 'peut-être seulement cachée',
    );
    galerie.droit = Acces.complet;
    expect(await apres(Tri.conservation), isNot(gardee));
    expect(jsonEncode(memoire.corbeille), isNot(gardee));
  });

  test('une photo revenue avant 90 jours retrouve son choix', () async {
    final p = rangement.aVoir(vacances).first;
    rangement.choisir(vacances, p, deplacer: true);
    await pumpEventQueue();
    final tout = galerie.contenu;
    galerie.contenu = tout.skip(1).toList();
    await ouvrir();
    expect(rangement.liste(vacances), isEmpty);
    galerie.contenu = tout;
    await ouvrir();
    expect(ids(rangement.liste(vacances)), [p.id]);
  });

  test('noms de dossier', () {
    expect(rangement.defaut('  '), DefautNom.vide);
    expect(rangement.defaut('a/b'), DefautNom.signe);
    expect(rangement.defaut('..'), DefautNom.signe);
    expect(rangement.defaut('vacances '), DefautNom.existe);
    expect(rangement.defaut('Été 2026'), isNull);
    expect(rangement.creer(' Été 2026 '), 'Pictures/Été 2026/');
    expect(rangement.dossiers.first.nom, 'Été 2026');
  });

  for (final echelle in [1.0, 2.0]) {
    testWidgets('parcours : dossier, gestes, vérification, fin (x$echelle)', (
      t,
    ) async {
      telephone(t);
      t.platformDispatcher.textScaleFactorTestValue = echelle;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(application(tri));
      await images(t);
      await t.tap(find.byTooltip('Vos photos'));
      await images(t);
      await t.scrollUntilVisible(find.text('Ranger dans un dossier'), 100);
      await t.ensureVisible(find.text('Ranger dans un dossier'));
      await t.pumpAndSettle();
      await t.tap(find.text('Ranger dans un dossier'));
      await images(t);
      await t.scrollUntilVisible(find.text('Nouveau dossier'), 100);
      await t.pumpAndSettle();
      await t.tap(find.text('Nouveau dossier'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'Famille');
      await t.tap(find.text('Créer et commencer'));
      await t.pumpAndSettle();
      expect(find.text('Ce dossier existe déjà.'), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Plage');
      await t.tap(find.text('Créer et commencer'));
      await images(t);
      expect(find.text('Vers « Plage »'), findsOneWidget);
      await t.drag(find.byType(Carte), const Offset(200, 0));
      await images(t);
      await t.drag(find.byType(Carte), const Offset(-200, 0));
      await images(t);
      await t.drag(find.byType(Carte), const Offset(200, 0));
      await images(t);
      expect(find.text('2 photos à déplacer'), findsOneWidget);
      expect(tri.liste, isEmpty);
      await t.tap(find.text('Vérifier'));
      await images(t);
      expect(find.text('2 photos vers « Plage »'), findsOneWidget);
      await t.tap(find.text('Laisser ici').first);
      await images(t);
      expect(find.text('Reste ici'), findsOneWidget);
      galerie.accepte = false;
      await t.tap(find.text('Déplacer 1 photo'));
      await images(t);
      expect(find.textContaining('Aucune photo n’a été dépl'), findsOneWidget);
      galerie.accepte = true;
      await t.tap(find.text('Déplacer 1 photo'));
      await images(t);
      expect(find.text('1 photo dans « Plage »'), findsOneWidget);
      expect(galerie.demandes, isEmpty, reason: 'rien n’est supprimé');
      await t.ensureVisible(find.text('Choisir un autre dossier'));
      await t.pumpAndSettle();
      await t.tap(find.text('Choisir un autre dossier'));
      await images(t);
      expect(find.text('Plage'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
