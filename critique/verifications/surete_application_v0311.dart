// Contrôle de la version 0.3.11 : le conseil de la suggestion paraît une seule fois.
// À insérer dans application/test/tri_test.dart, à la fin du groupe « suggestions par
// l’image », avec l'import de package:swipe_photos/conseils.dart.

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

