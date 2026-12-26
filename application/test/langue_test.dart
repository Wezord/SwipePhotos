import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:swipe_photos/apparence.dart' show police;
import 'package:swipe_photos/apprentissage.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/langue.dart';
import 'package:swipe_photos/langues/textes.dart';
import 'package:swipe_photos/tri.dart';

import 'tri_test.dart';

/// Les polices du téléphone : celle des tests a des lettres bien plus larges.
Future<void> chargerPolices() async {
  final schibsted = FontLoader(police);
  for (final style in ['Regular', 'Bold', 'ExtraBold']) {
    final octets = File(
      'polices/SchibstedGrotesk-$style.ttf',
    ).readAsBytesSync();
    schibsted.addFont(Future.value(ByteData.sublistView(octets)));
  }
  await schibsted.load();
  final dossier =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  for (final nom in ['Roboto', 'FlutterTest']) {
    final roboto = FontLoader(nom);
    for (final style in ['Regular', 'Bold', 'Black']) {
      final octets = File('$dossier/Roboto-$style.ttf').readAsBytesSync();
      roboto.addFont(Future.value(ByteData.sublistView(octets)));
    }
    await roboto.load();
  }
}

void main() {
  setUpAll(chargerPolices);

  final anglais = ChargeurTextes.pour(const Locale('en'));
  final francais = ChargeurTextes.pour(const Locale('fr'));

  test('dates, tailles et pluriels suivent la langue', () {
    final d = DateTime(2026, 1, 1);
    expect(francais.jour(d), '1er janvier 2026');
    expect(anglais.jour(d), 'January 1, 2026');
    expect(francais.poids(2500000), '2,5\u00a0Mo');
    expect(anglais.poids(2500000), '2.5\u00a0MB');
    expect(anglais.poids(1500000000), '1.5\u00a0GB');
    expect(anglais.poids(500), '1\u00a0KB');
    // Zéro est au singulier en français, au pluriel en anglais.
    expect(
      [
        for (final n in [0, 1, 2]) francais.nombre(Media.photo, n),
      ],
      [
        '0 photo', '1 photo', '2 photos', //
      ],
    );
    expect(
      [
        for (final n in [0, 1, 2]) anglais.nombre(Media.video, n),
      ],
      [
        '0 videos', '1 video', '2 videos', //
      ],
    );
    expect(anglais.laLaisser(1), 'Leave it');
    expect(anglais.laLaisser(2), 'Leave them');
  });

  test('une langue inconnue donne l’anglais', () {
    expect(ChargeurTextes.pour(const Locale('de')).code, 'en');
    expect(ChargeurTextes.pour(const Locale('fr', 'CA')).code, 'fr');
  });

  test('chaque langue a son code, son nom et la même politique', () {
    expect({for (final l in langues) l.code}, hasLength(langues.length));
    expect({for (final l in langues) l.nom}, hasLength(langues.length));
    List<int> plan(Textes t) => [
      for (final (_, paragraphes) in t.politique) paragraphes.length,
    ];
    for (final l in langues) {
      expect(plan(l), plan(francais), reason: l.nom);
    }
  });

  group('le choix', () {
    String? garde;
    Langue ouvrir() =>
        Langue(lire: () async => garde, ecrire: (c) async => garde = c);
    setUp(() => garde = null);

    test('est retrouvé après fermeture', () async {
      final langue = ouvrir();
      await langue.demarrer();
      expect(langue.locale, isNull);
      await langue.choisir('en');
      final suivant = ouvrir();
      await suivant.demarrer();
      expect(suivant.locale, const Locale('en'));
      await suivant.choisir(null);
      expect(garde, isNull);
    });

    test(
      'une langue retirée ou une mémoire en panne : celle du téléphone',
      () async {
        garde = 'xx';
        final langue = ouvrir();
        await langue.demarrer();
        expect(langue.code, isNull);
        final panne = Langue(
          lire: () async => throw StateError('panne'),
          ecrire: (_) async => throw StateError('panne'),
        );
        await panne.demarrer();
        await panne.choisir('en');
        expect(panne.code, 'en');
      },
    );
  });

  testWidgets('changer de langue change tous les écrans', (t) async {
    telephone(t);
    final photos = Tri(FausseGalerie([photo(1), photo(2)]), FausseMemoire());
    await photos.demarrer();
    await t.pumpWidget(application(photos));
    await images(t);
    await t.tap(find.byTooltip('Vos photos'));
    await images(t);
    await t.tap(find.byIcon(Icons.language));
    await images(t);
    expect(find.byTooltip('Retour'), findsOneWidget);
    await t.tap(find.text('English'));
    await images(t);
    expect(find.text('Language'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await images(t);
    expect(find.text('Your photos'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await images(t);
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Supprimer'), findsNothing);
  });

  testWidgets('sans choix, la langue du téléphone', (t) async {
    telephone(t);
    final photos = Tri(FausseGalerie([photo(1)]), FausseMemoire());
    await photos.demarrer();
    t.platformDispatcher.localesTestValue = const [Locale('fr', 'BE')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await t.pumpWidget(application(photos, null, Langue()));
    await images(t);
    expect(find.text('Supprimer'), findsOneWidget);
    t.platformDispatcher.localesTestValue = const [Locale('de')];
    await images(t);
    expect(find.text('Delete'), findsOneWidget);
  });

  for (final l in langues) {
    testWidgets(
      'rien ne déborde sur un petit écran, en grand texte : ${l.nom}',
      (t) async {
        t.view
          ..devicePixelRatio = 1
          ..physicalSize = const Size(320, 640);
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final galerie = FausseGalerie([
          for (var i = 0; i < 60; i++) photo(i, type: TypePhoto.capture),
        ]);
        final photos = Tri(galerie, FausseMemoire());
        final videos = Tri(FausseGalerie([], Media.video), FausseMemoire());
        await t.pumpWidget(
          application(photos, videos, Langue()..choisir(l.code)),
        );
        await images(t);
        Future<void> toucher(Finder f) async {
          await t.ensureVisible(f);
          await images(t);
          await t.tap(f);
          await images(t);
        }

        Future<void> retour() => toucher(find.byType(BackButton));
        await photos.demarrer();
        await images(t);
        for (
          var i = 0;
          i < 10 && find.text(l.questionOui).evaluate().isEmpty;
          i++
        ) {
          await toucher(find.text(l.supprimer));
          await t.pump(const Duration(milliseconds: 300));
        }
        await toucher(find.text(l.questionOui));
        final conseil = find.textContaining(l.suggestion, findRichText: true);
        for (var i = 0; i < 30 && conseil.evaluate().isEmpty; i++) {
          await toucher(find.text(l.supprimer));
          await t.pump(const Duration(milliseconds: 300));
        }
        expect(conseil, findsOneWidget);
        await toucher(find.byTooltip(l.vos(Media.photo)));
        for (final ligne in [l.habitudes, l.langue, l.confidentialite]) {
          await t.scrollUntilVisible(
            find.text(ligne),
            100,
            scrollable: find.byType(Scrollable).last,
          );
          await toucher(find.text(ligne));
          await t.drag(find.byType(Scrollable).last, const Offset(0, -3000));
          await images(t);
          await retour();
        }
        await t.scrollUntilVisible(
          find.text(l.aVerifier),
          -100,
          scrollable: find.byType(Scrollable).last,
        );
        await toucher(find.text(l.aVerifier));
        while (find.text(l.voirLaSuite).evaluate().isNotEmpty) {
          await toucher(find.text(l.voirLaSuite));
        }
        await toucher(find.byType(FilledButton));
        expect(find.text(l.sauvegardeTitre(Media.photo)), findsOneWidget);
        await toucher(find.text(l.sauvegardeCompris));
        expect(find.text(l.voirCorbeille(Media.photo)), findsOneWidget);
        await toucher(find.text(l.voirCorbeille(Media.photo)));
        await t.drag(find.byType(Scrollable).last, const Offset(0, -5000));
        await images(t);
        expect(find.text(l.laisserDansCorbeille), findsOneWidget);
      },
    );
  }
}
