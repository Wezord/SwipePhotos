// Contrôles de la version 0.3.9. À insérer dans application/test/tri_test.dart, à la
// fin du groupe « suggestions par l’image ». Ils affichent, sans rien exiger.
// J : des photos jumelles ne sont jamais proposées. K : durée d'une mise à jour de
// l'écran « Celles-ci aussi ? » dans une grande galerie.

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
