// Contrôles de la version 0.3.8 : ceux de la 0.3.7, plus « Passer » un groupe et le
// geste après un pincement. Même mode d'emploi que surete_application_v037.dart.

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
      expect(find.textContaining('upprimer 3'), findsNothing);
      await t.tap(find.text('Garder les 4'));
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
      await grille(t, 4);
      await t.tap(find.text('Garder').first);
      await t.pumpAndSettle();
      print('H bouton : ${boutons(t)}');
      await t.drag(tuile(2), const Offset(150, 0));
      await t.pumpAndSettle();
      print('H + swipe droite : ${boutons(t)}');
      expect(find.textContaining('upprimer 2'), findsNothing);
    });

    testWidgets('I apres un pincement, un seul doigt choisit encore', (t) async {
      await grille(t, 3);
      final a = await t.startGesture(t.getCenter(tuile(1)), pointer: 21);
      final b = await t.startGesture(t.getCenter(tuile(2)), pointer: 22);
      await a.cancel();
      await b.moveBy(const Offset(60, 0));
      await b.up();
      await t.pumpAndSettle();
      await t.drag(tuile(1), const Offset(-150, 0));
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
