import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/conseils.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/langue.dart';
import 'package:swipe_photos/tri.dart';

import 'langue_test.dart' show chargerPolices;
import 'tri_test.dart';

void main() {
  late FausseGalerie galerie;
  late FausseMemoire memoire;
  late Tri tri;

  setUpAll(chargerPolices);
  setUp(() {
    galerie = FausseGalerie([for (var i = 0; i < 12; i++) photo(i)]);
    memoire = FausseMemoire();
    tri = Tri(galerie, memoire, hasard: Random(1), horloge: () => maintenant);
  });

  Future<void> glisser(WidgetTester t, double dx) async {
    await t.drag(find.byType(Glissable).first, Offset(dx, 0));
    await images(t);
  }

  Finder phrase(String debut) => find.textContaining(debut, findRichText: true);

  for (final (echelle, taille) in [
    (1.0, const Size(393, 852)),
    (2.0, const Size(360, 640)),
  ]) {
    testWidgets('l’essai depuis l’accueil, puis l’accès (x$echelle)', (
      t,
    ) async {
      galerie.droit = Acces.refuse;
      telephone(t);
      t.view.physicalSize = taille;
      t.platformDispatcher.textScaleFactorTestValue = echelle;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(application(tri));
      await images(t);
      await t.ensureVisible(find.text('Essayer le geste'));
      await t.pumpAndSettle();
      await t.tap(find.text('Essayer le geste'));
      await images(t);

      expect(phrase('Elle est floue.'), findsOneWidget);
      await glisser(t, 200);
      expect(phrase('À gauche, pour l’écarter.'), findsOneWidget);
      await glisser(t, -200);
      expect(phrase('Celle-ci est nette.'), findsOneWidget);
      await glisser(t, -200);
      expect(phrase('À droite, pour la garder.'), findsOneWidget);
      await t.tap(find.text('Garder'));
      await images(t);
      await t.tap(find.text('Vacances'));
      await images(t);
      expect(find.text('Vers « Vacances »'), findsOneWidget);
      await glisser(t, -200);
      expect(phrase('À droite, vers « Vacances ».'), findsOneWidget);
      await glisser(t, 200);

      expect(find.text('L’IA apprend de vos choix'), findsOneWidget);
      expect(phrase('Elle peut se tromper.'), findsOneWidget);
      await t.ensureVisible(find.text('Continuer'));
      await t.pumpAndSettle();
      await t.tap(find.text('Continuer'));
      await images(t);
      expect(find.text('C’est tout'), findsOneWidget);
      expect(tri.etat, Etat.accueil, reason: 'rien n’est encore demandé');
      expect(memoire.choix, isEmpty);
      galerie.droit = Acces.complet;
      await t.ensureVisible(find.text('Montrer mes photos').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Montrer mes photos').last);
      await images(t);
      expect(tri.etat, Etat.pret);
      expect(find.text('C’est tout'), findsNothing);
      expect(tri.restantes, 12);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('« Passer » sort de l’essai et montre les photos', (t) async {
    galerie.droit = Acces.refuse;
    telephone(t);
    await t.pumpWidget(application(tri));
    await images(t);
    await t.tap(find.text('Essayer le geste'));
    await images(t);
    galerie.droit = Acces.complet;
    await t.tap(find.text('Passer'));
    await images(t);
    expect(tri.etat, Etat.pret);
  });

  testWidgets('« Comment trier » mène au vrai rangement', (t) async {
    await t.runAsync(tri.demarrer);
    telephone(t);
    await t.pumpWidget(application(tri));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    await t.scrollUntilVisible(
      find.text('Comment trier'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(find.text('Comment trier'));
    await images(t);
    expect(phrase('yeux fermés'), findsOneWidget);
    await t.tap(find.text('Ranger'));
    await images(t);
    await t.tap(find.text('Famille'));
    await images(t);
    await glisser(t, 200);
    expect(find.text('L’IA apprend de vos choix'), findsNothing);
    await t.tap(find.text('Ranger mes photos'));
    await images(t);
    expect(find.text('Nouveau dossier'), findsOneWidget);
    expect(tri.restantes, 12);
  });

  testWidgets('chaque conseil vient une fois, puis cède la place', (t) async {
    List<String>? gardes;
    final conseils = Conseils(
      lire: () async => gardes,
      ecrire: (vus) async => gardes = vus,
    );
    await t.runAsync(tri.demarrer);
    telephone(t);
    await t.pumpWidget(
      application(tri, null, Langue()..choisir('fr'), conseils),
    );
    await images(t);
    final liste = phrase('Écartée, pas supprimée.');
    final ranger = phrase('Des photos à ranger ?');

    await glisser(t, 200);
    expect(liste, findsNothing);
    await glisser(t, -200);
    expect(liste, findsOneWidget);
    expect(gardes, ['liste']);
    await glisser(t, -200);
    expect(liste, findsNothing, reason: 'une seule fois');
    expect(find.text('Vérifier'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await glisser(t, 200);
    }
    expect(ranger, findsNothing);
    await glisser(t, 200);
    expect(ranger, findsOneWidget);
    await t.tap(find.text('Ranger'));
    await images(t);
    expect(find.text('Nouveau dossier'), findsOneWidget);
    await t.binding.handlePopRoute();
    await images(t);
    expect(ranger, findsOneWidget, reason: 'jusqu’au choix suivant');
    await glisser(t, 200);
    expect(ranger, findsNothing);

    final ensuite = Conseils(lire: () async => gardes);
    await ensuite.demarrer();
    expect(ensuite.vu(Conseil.ranger), isTrue);
    expect(ensuite.vu(Conseil.semblables), isFalse);
  });

  test('des conseils illisibles n’empêchent pas d’ouvrir', () async {
    final c = Conseils(lire: () async => throw StateError('abîmé'));
    await c.demarrer();
    expect(c.vu(Conseil.liste), isFalse);
  });
}
