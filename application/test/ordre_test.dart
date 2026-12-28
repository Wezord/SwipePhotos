import 'dart:math';
import 'dart:ui';

import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show BackButton;
import 'package:swipe_photos/carte.dart';
import 'package:swipe_photos/galerie.dart';
import 'package:swipe_photos/langue.dart';
import 'package:swipe_photos/langues/textes.dart';
import 'package:swipe_photos/rangement.dart';
import 'package:swipe_photos/tri.dart';

import 'langue_test.dart' show chargerPolices;
import 'tri_test.dart'
    show
        FausseGalerie,
        FausseMemoire,
        application,
        ids,
        image,
        images,
        telephone;

Photo le(DateTime date, [String? id]) => Photo(
  id: id ?? '${date.year}-${date.month}-${date.day}',
  date: date,
  largeur: 400,
  hauteur: 300,
  dossier: 'DCIM/Camera/',
);

void main() {
  late FausseGalerie galerie;
  late FausseMemoire memoire;

  /// Dix photos par mois, de janvier 2024 à décembre 2025.
  List<Photo> deuxAns() => [
    for (var a = 2025; a >= 2024; a--)
      for (var m = 12; m > 0; m--)
        for (var j = 10; j > 0; j--) le(DateTime(a, m, j)),
  ];

  Future<Tri> ouvrir({int graine = 1, bool auHasard = false}) async {
    final tri = Tri(
      galerie,
      memoire,
      departAuHasard: auHasard,
      hasard: Random(graine),
      horloge: () => DateTime(2026, 6),
    );
    await tri.demarrer();
    return tri;
  }

  String mois(Photo p) => '${p.date.year}-${p.date.month}';

  /// Garde tout ce qui reste, et rend les photos dans leur ordre de passage.
  List<Photo> toutGarder(Tri tri) {
    final vues = <Photo>[];
    while (tri.courante != null) {
      final p = tri.courante!;
      vues.add(p);
      expect(tri.choisir(p, supprimer: false), isTrue);
    }
    return vues;
  }

  setUp(() {
    galerie = FausseGalerie(deuxAns());
    memoire = FausseMemoire();
  });

  group('départ au hasard', () {
    test('change d’une ouverture à l’autre, et tout passe une fois', () async {
      final departs = <String>{};
      for (var graine = 0; graine < 12; graine++) {
        departs.add(
          mois((await ouvrir(graine: graine, auHasard: true)).courante!),
        );
      }
      expect(departs.length, greaterThan(4));

      final vues = toutGarder(await ouvrir(graine: 3, auHasard: true));
      expect(vues, hasLength(240));
      expect(ids(vues).toSet(), hasLength(240));
      // Mois par mois en remontant le temps, puis les plus récents.
      final suite = <String>[];
      for (final p in vues) {
        if (suite.lastOrNull != mois(p)) suite.add(mois(p));
      }
      expect(suite, hasLength(24), reason: 'aucun mois coupé en deux');
      final tous = [
        for (final a in [2025, 2024])
          for (var m = 12; m > 0; m--) '$a-$m',
      ];
      final i = tous.indexOf(suite.first);
      expect(suite, [...tous.skip(i), ...tous.take(i)]);
    });

    test('la reprise garde les choix, sans rien écrire de nouveau', () async {
      final tri = await ouvrir(auHasard: true);
      final triees = <String>{};
      for (var i = 0; i < 5; i++) {
        triees.add(tri.courante!.id);
        tri.choisir(tri.courante!, supprimer: true);
      }
      await tri.melanger();
      await tri.choisirPeriode((annee: 2024, mois: 3));
      await tri.reessayer();
      final suivant = await ouvrir(graine: 9, auHasard: true);
      expect(ids(suivant.liste).toSet(), triees);
      expect(suivant.restantes, 235);
      expect(suivant.melangees, isFalse);
      expect(suivant.periode, isNull);
    });

    test('une galerie vide ou déjà triée s’ouvre', () async {
      galerie = FausseGalerie([]);
      expect((await ouvrir(auHasard: true)).courante, isNull);
    });
  });

  group('mélanger', () {
    test('tout passe une fois, sur bien plus d’un mois', () async {
      final tri = await ouvrir();
      await tri.melanger();
      expect(tri.restantes, 240);
      final vues = toutGarder(tri);
      expect(ids(vues).toSet(), hasLength(240));
      expect(vues.take(20).map(mois).toSet().length, greaterThan(8));
    });

    test(
      'un groupe semblable reste entier, avec « Passer » et « Annuler »',
      () async {
        // Vingt séries de trois photos semblables, prises à dix secondes d'écart.
        galerie = FausseGalerie([
          for (var s = 0; s < 20; s++)
            for (var i = 0; i < 3; i++)
              le(
                DateTime(
                  2025,
                  6,
                  28 - s,
                  12,
                ).subtract(Duration(seconds: 10 * i)),
                '$s-$i',
              ),
        ]);
        for (final p in galerie.contenu) {
          galerie.images[p.id] = image(int.parse(p.id.split('-').first));
        }
        final tri = await ouvrir();
        await tri.melanger();
        final passe = ids(tri.groupe!);
        tri.passer();
        await pumpEventQueue();
        expect(ids(tri.groupe!).toSet().intersection(passe.toSet()), isEmpty);
        tri.annuler();
        expect(ids(tri.groupe!).toSet(), passe.toSet());
        final series = <String>[];
        while (tri.courante != null) {
          final groupe = tri.groupe!;
          final serie = {for (final p in groupe) p.id.split('-').first};
          expect((groupe.length, serie.length), (3, 1));
          series.add(serie.single);
          expect(tri.choisirGroupe(groupe, {groupe.first.id}), isTrue);
          await pumpEventQueue();
        }
        expect(series.toSet(), hasLength(20));
        expect(series, isNot([for (var s = 0; s < 20; s++) '$s']));
        expect(tri.liste, hasLength(40));
      },
    );

    test('des photos prises à la suite se suivent, même différentes', () async {
      galerie = FausseGalerie([
        for (var s = 0; s < 40; s++)
          for (var i = 0; i < 4; i++)
            le(
              DateTime(2025, 6, 28, 12).subtract(Duration(days: s, minutes: i)),
              '$s-$i',
            ),
      ]);
      final tri = await ouvrir();
      await tri.melanger();
      final ordre = [
        for (final p in tri.prochaines(200).skip(20)) p.id.split('-').first,
      ];
      var changements = 0;
      for (var i = 1; i < ordre.length; i++) {
        if (ordre[i] != ordre[i - 1]) changements++;
      }
      expect(changements, lessThan(45), reason: '35 séries, presque intactes');
    });

    test('« Par date » reprend autour de la photo affichée', () async {
      final tri = await ouvrir();
      await tri.melanger();
      final ici = mois(tri.courante!);
      await tri.remettreParDate();
      expect(mois(tri.courante!), ici);
      expect(toutGarder(tri).map(mois).toSet(), hasLength(24));
    });

    test('« Annuler » retrouve un choix fait avant', () async {
      final tri = await ouvrir();
      final p = tri.courante!;
      tri.choisir(p, supprimer: true);
      await tri.melanger();
      tri.annuler();
      expect(tri.courante!.id, p.id);
      expect((tri.liste.length, tri.restantes), (0, 240));
    });
  });

  group('période', () {
    test('un mois, une année, puis toute la galerie', () async {
      final tri = await ouvrir();
      expect(tri.aTrierParMois.keys, [2025, 2024]);
      expect(tri.aTrierParMois[2024]![3], 10);
      await tri.choisirPeriode((annee: 2024, mois: 3));
      expect(tri.restantes, 10);
      final vues = toutGarder(tri);
      expect(vues.map(mois).toSet(), {'2024-3'});
      expect(tri.sessionReussie, isFalse, reason: 'il en reste ailleurs');
      expect(tri.aTrierEnTout, 230);
      expect(tri.aTrierParMois[2024]!.containsKey(3), isFalse);
      await tri.choisirPeriode((annee: 2024, mois: null));
      expect(tri.restantes, 110);
      await tri.melanger();
      expect(tri.restantes, 110);
      await tri.choisirPeriode(null);
      expect(tri.restantes, 230);
      expect(toutGarder(tri), hasLength(230));
      expect(tri.sessionReussie, isTrue);
    });

    test('« Annuler » puis « Passer » une photo d’une autre période', () async {
      final tri = await ouvrir();
      final p = tri.courante!;
      tri.choisir(p, supprimer: true);
      await tri.choisirPeriode((annee: 2024, mois: 1));
      tri.annuler();
      expect(tri.courante!.id, p.id);
      expect(tri.liste, isEmpty);
      tri.passer();
      expect(mois(tri.courante!), '2024-1');
      expect(tri.restantes, 10);
      await tri.choisirPeriode(null);
      expect(tri.restantes, 240, reason: 'la photo passée n’est pas perdue');
    });

    test('un groupe à cheval sur deux mois reste entier', () async {
      galerie = FausseGalerie([
        le(DateTime(2025, 3, 1, 0, 0, 10), 'mars'),
        le(DateTime(2025, 2, 28, 23, 59, 50), 'fevrier'),
        le(DateTime(2025, 2, 10), 'seule'),
      ]);
      galerie.images.addAll({
        for (final (i, p) in galerie.contenu.indexed) p.id: image(i ~/ 2),
      });
      final tri = await ouvrir();
      await tri.choisirPeriode((annee: 2025, mois: 2));
      if (tri.groupe == null) tri.passer();
      await pumpEventQueue();
      expect(ids(tri.groupe!).toSet(), {'mars', 'fevrier'});
      expect(tri.peutPasser, isTrue);
      tri.passer();
      expect(tri.courante!.id, 'seule');
      expect(tri.restantes, 2);
    });

    test(
      'la liste, la suppression et « Ranger » gardent toute la galerie',
      () async {
        final tri = await ouvrir();
        final p = tri.courante!;
        tri.choisir(p, supprimer: true);
        await tri.choisirPeriode((annee: 2024, mois: 5));
        await tri.melanger();
        final rangement = Rangement(tri);
        addTearDown(rangement.dispose);
        expect(rangement.aVoir('Pictures/A/'), hasLength(239));
        expect(ids(rangement.aVoir('Pictures/A/')).first, isNot(p.id));
        expect(ids(tri.liste), [p.id]);
        expect((await tri.supprimer(tri.liste)).nombre, 1);
        expect(ids(tri.corbeille), [p.id]);
        expect(tri.restantes, 10);
        // Relire la galerie, comme après un rangement, garde ordre et période.
        await tri.relire();
        expect((tri.restantes, tri.melangees), (10, true));
      },
    );
  });

  test(
    'les vidéos passent toujours de la plus lourde à la plus légère',
    () async {
      galerie = FausseGalerie(deuxAns().take(6).toList(), Media.video);
      for (final (i, p) in galerie.contenu.indexed) {
        galerie.lourdes[p.id] = 1000 * (i + 1);
      }
      final tri = await ouvrir(auHasard: true);
      await tri.melanger();
      await tri.choisirPeriode((annee: 2024, mois: null));
      expect((tri.melangees, tri.periode), (false, null));
      expect(ids(toutGarder(tri)), ids(galerie.contenu.reversed));
    },
  );

  testWidgets('mélanger, choisir un mois, le finir, puis tout trier', (
    t,
  ) async {
    telephone(t);
    galerie = FausseGalerie([
      for (final (a, m) in [(2025, 8), (2025, 7), (2019, 8)])
        for (var j = 2; j > 0; j--) le(DateTime(a, m, j)),
    ]);
    final tri = await ouvrir();
    await t.pumpWidget(application(tri));
    await images(t);
    await t.tap(find.text('Mélanger'));
    await images(t);
    expect(tri.melangees, isTrue);
    await t.tap(find.text('Par date'));
    await images(t);
    expect(tri.melangees, isFalse);

    await t.tap(find.text('Période'));
    await images(t);
    expect(find.text('6 photos à trier'), findsOneWidget);
    await t.tap(find.text('2019'));
    await images(t);
    await t.tap(find.text('Août 2019'));
    await images(t);
    expect(find.text('Août 2019'), findsOneWidget);
    expect(tri.restantes, 2);
    for (var i = 0; i < 2; i++) {
      await t.drag(find.byType(Carte), const Offset(200, 0));
      await images(t);
    }
    expect(find.text('Août 2019 : tout est trié'), findsOneWidget);
    expect(
      find.text('4 photos à trier dans le reste de votre galerie.'),
      findsOneWidget,
    );
    await t.tap(find.text('Trier toute la galerie'));
    await images(t);
    expect(tri.restantes, 4);
    expect(find.text('Période'), findsOneWidget);
  });

  for (final l in langues) {
    testWidgets('petit écran et grand texte : ${l.nom}', (t) async {
      t.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.runAsync(chargerPolices);
      final tri = await ouvrir();
      await tri.choisirPeriode((annee: 2025, mois: 9));
      await t.pumpWidget(application(tri, null, Langue()..choisir(l.code)));
      await images(t);
      expect(t.getSize(find.byType(Carte)).height, greaterThan(90));
      await t.tap(find.textContaining('2025').last);
      await images(t);
      expect(find.text(l.periodeTitre), findsOneWidget);
      await t.drag(find.byType(Scrollable).last, const Offset(0, -3000));
      await images(t);
      await t.tap(find.byType(BackButton).hitTestable(), warnIfMissed: false);
      expect(t.takeException(), isNull);
    });
  }
}
