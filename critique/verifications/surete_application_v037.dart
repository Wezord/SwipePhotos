// Contrôles de la version 0.3.7. À insérer dans application/test/tri_test.dart,
// à la fin du groupe « photos semblables », avec ces imports en plus :
//   package:material_ui/material_ui.dart (Text)
//   package:swipe_photos/langues/francais.dart et anglais.dart
// Ils affichent ce qui se passe, sans rien exiger.

    String boutons(WidgetTester t) => [
      for (final e in t.widgetList<Text>(find.byType(Text))) e.data ?? '',
    ].where((s) => s.contains('arder') || s.contains('upprimer')).join(' | ');
    Finder tuile(int n) => find.bySemanticsLabel(RegExp('^Agrandir la photo $n'));
    Future<void> grille(WidgetTester t, int n, {bool voir = true}) async {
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
      await grille(t, 2);
      final a = await t.startGesture(t.getCenter(tuile(1)), pointer: 1);
      final b = await t.startGesture(t.getCenter(tuile(2)), pointer: 2);
      for (var i = 0; i < 12; i++) {
        await a.moveBy(const Offset(-10, 0));
        await b.moveBy(const Offset(10, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await t.pumpAndSettle();
      print('A ${t.getCenter(tuile(1))} ${t.getCenter(tuile(2))} ${boutons(t)}'); print('A liste=${ids(tri.liste)} groupe=${tri.groupe?.length}');
    });

    testWidgets('A2 deux doigts l un apres l autre', (t) async {
      await grille(t, 2);
      final a = await t.startGesture(t.getCenter(tuile(1)), pointer: 11);
      final b = await t.startGesture(t.getCenter(tuile(2)), pointer: 12);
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
      await grille(t, 4);
      await t.drag(tuile(1), const Offset(-150, 0));
      await t.pumpAndSettle();
      print('B gauche : ${boutons(t)}');
      await t.drag(tuile(1), const Offset(150, 0));
      await t.pumpAndSettle();
      print('B droite : ${boutons(t)}');
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.textContaining('upprimer 3'));
      await t.pumpAndSettle();
      print('B liste=${ids(tri.liste)}');
    });

    testWidgets('C garder une seule puis voir ensemble', (t) async {
      await grille(t, 4, voir: false);
      await t.drag(find.byType(Carte), const Offset(200, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Voir les 4 ensemble'));
      await images(t);
      print('C : ${boutons(t)}');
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
