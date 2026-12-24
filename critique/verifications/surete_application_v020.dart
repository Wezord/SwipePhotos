// Rejoue la logique de la version 0.2.0 (106b46c) avec une fausse galerie.
// Préparation des fichiers : voir l'en-tête de surete_application.dart ; ajouter
// semblables.dart, et listEquals et visibleForTesting au bouchon.
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'apprentissage.dart';
import 'galerie.dart';
import 'memoire.dart';
import 'semblables.dart';
import 'tri.dart';

/// Groupe g, copie c : même image dans un groupe, dates à 10 s près.
Photo ph(int g, int c, {TypePhoto type = TypePhoto.autre}) => Photo(
  id: '$g-$c',
  date: DateTime(2026, 1, 28).subtract(Duration(minutes: 10 * g, seconds: 10 * c)),
  largeur: 400, hauteur: 300, type: type);

class G implements Galerie {
  G(this.contenu);
  List<Photo> contenu, bac = [];
  final lots = <int>[], effaces = <String>[];
  void Function(int)? apresLot;
  bool refuse = false;
  @override
  Future<Acces> acces() async => Acces.complet;
  @override
  Future<List<Photo>> photos() async => [...contenu]..sort((a, b) => b.date.compareTo(a.date));
  @override
  Future<int> poids(Photo p) async => 1;
  @override
  Future<void> oublierApercus() async {}
  @override
  Future<bool> contientUnCode(Photo p) async => false;
  @override
  Future<Signature> signature(Photo p) async {
    final h = Random(int.parse(p.id.split('-')[0]) + 1), o = Uint8List(32 * 32 * 4);
    for (var i = 0; i < o.length; i++) { o[i] = h.nextInt(256); }
    return Signature.depuisRgba(32, 32, o);
  }
  @override
  Future<Lieu> lieu(Photo p) async =>
      bac.any((x) => x.id == p.id) ? Lieu.corbeille
      : contenu.any((x) => x.id == p.id) ? Lieu.galerie : Lieu.absente;
  @override
  Future<Set<String>> effacer(List<Photo> l) async {
    // Comme GalerieTelephone : seulement ce qui est encore à la corbeille.
    final s = {for (final p in l) if (bac.any((x) => x.id == p.id)) p.id};
    bac.removeWhere((p) => s.contains(p.id));
    effaces.addAll(s);
    return s;
  }
  @override
  Future<Set<String>> mettreALaCorbeille(List<Photo> l) async {
    if (refuse) return {};
    final s = {for (final p in l) p.id};
    lots.add(l.length);
    bac.addAll(contenu.where((p) => s.contains(p.id)));
    contenu = contenu.where((p) => !s.contains(p.id)).toList();
    apresLot?.call(lots.length);
    return s;
  }
  @override
  dynamic noSuchMethod(Invocation i) => Future.value();
}

class M implements Memoire {
  final d = <String, String>{};
  bool plein = false;
  Object? l(String k) => d[k] == null ? null : jsonDecode(d[k]!);
  void e(String k, Object x) { if (plein) throw StateError('plein'); d[k] = jsonEncode(x); }
  @override
  Future<Map<String, bool>> lire() async => Map<String, bool>.from((l('c') ?? {}) as Map);
  @override
  Future<void> ecrire(Map<String, bool> x) async => e('c', x);
  @override
  Future<Object?> lireHabitudes() async => l('h');
  @override
  Future<void> ecrireHabitudes(Object x) async => e('h', x);
  @override
  Future<Object?> lireCorbeille() async => l('b');
  @override
  Future<void> ecrireCorbeille(Object x) async => e('b', x);
  @override
  Future<Object?> lireCodes() async => l('q');
  @override
  Future<void> ecrireCodes(Object x) async => e('q', x);
}

Future<void> calme([int ms = 40]) => Future.delayed(Duration(milliseconds: ms));
Future<Tri> ouvrir(G g, M m) async {
  final t = Tri(g, m, hasard: Random(1));
  await t.demarrer();
  await calme();
  return t;
}
Photo de(Tri t, String id) => t.liste.firstWhere((p) => p.id == id);

/// Garde la copie 0 de chaque groupe, supprime les autres.
Future<int> toutGrouper(Tri t) async {
  var n = 0;
  while (t.courante != null) {
    for (var i = 0; i < 60 && t.groupe == null; i++) {
      await calme(1);
    }
    final g = t.groupe;
    if (g == null) { t.choisir(t.courante!, supprimer: false); continue; }
    n++;
    t.choisirGroupe(g, {for (final p in g) if (p.id.endsWith('-0')) p.id});
    await calme(2);
  }
  await calme();
  return n;
}

/// Groupes sans aucune copie, ni dans la galerie ni à la corbeille.
int perdus(G g, int n) => n - {for (final p in [...g.contenu, ...g.bac]) p.id.split('-')[0]}.length;
int horsGalerie(G g, int n) => n - {for (final p in g.contenu) p.id.split('-')[0]}.length;

void main() async {
  const n = 260;
  List<Photo> trois() => [for (var g = 0; g < n; g++) for (var c = 0; c < 3; c++) ph(g, c)];
  {
    final g = G(trois()), m = M();
    final t = await ouvrir(g, m);
    final vus = await toutGrouper(t);
    // Pendant la première confirmation, les photos gardées disparaissent.
    g.apresLot = (k) { if (k == 1) g.contenu.removeWhere((p) => p.id.endsWith('-0')); };
    final b = await t.supprimer(t.liste);
    print('A. $vus groupes, lots ${g.lots}, parties ${b.nombre}, retenues ${b.dernieres}, '
        'groupes absents de la galerie ${horsGalerie(g, n)}, perdus ${perdus(g, n)}');
    final t2 = await ouvrir(g, m);
    final e = await t2.effacer(t2.corbeille);
    print('   relancée puis effacer tout : effacées ${e.nombre}, mises de côté ${e.dernieres.length}, perdus ${perdus(g, n)}');
  }
  {
    final g = G(trois()), m = M();
    final t = await ouvrir(g, m);
    await toutGrouper(t);
    await t.supprimer(t.liste);
    t.toutOublier();
    g.contenu.clear();
    final t2 = await ouvrir(g, m);
    final e = await t2.effacer(t2.corbeille);
    print('B. tout oublier, relance, gardées disparues, effacer ${t2.corbeille.length + e.nombre} : effacées ${e.nombre}, '
        'mises de côté ${e.dernieres.length}, perdus ${perdus(g, n)}');
  }
  for (final ensemble in [true, false]) {
    final g = G([ph(0, 0), ph(0, 1), ph(1, 0)]), m = M();
    final t = await ouvrir(g, m);
    await toutGrouper(t);
    final a = g.contenu.firstWhere((p) => p.id == '0-0');
    if (!ensemble) await t.supprimer(t.liste);
    t.changer(a, supprimer: true);
    final b = await t.supprimer(t.liste);
    print('C. gardée finalement supprimée, ${ensemble ? 'même demande' : 'demande suivante'} : '
        'retenues ${b.dernieres}, copies restant dans la galerie ${g.contenu.where((p) => p.id.startsWith('0-')).length}');
  }
  {
    final g = G([ph(0, 0), ph(0, 1), ph(1, 0)]), m = M();
    final t = await ouvrir(g, m);
    await toutGrouper(t);
    final a = g.contenu.firstWhere((p) => p.id == '0-0');
    m.plein = true;
    t.changer(a, supprimer: true); await calme();
    t.changer(a, supprimer: false); await calme();
    final b = await t.supprimer(t.liste);
    await t.choisirPhotos();
    print('D. mémoire pleine : demandes ${g.lots.length}, signalée ${b.memoireEnPanne}, gardée redevenue à supprimer ${t.aSupprimer(a)}');
  }
  {
    final g = G([ph(0, 0), ph(0, 1), ph(0, 2), ph(1, 0)]), m = M();
    final t = await ouvrir(g, m); await calme();
    final p = t.courante!;
    t.separer(); t.choisir(p, supprimer: true); t.annuler();
    print('E. voir une par une puis annuler : groupe ${t.groupe?.length}, liste ${t.liste.length}');
    g.refuse = true;
    t.choisir(p, supprimer: true);
    final b = await t.supprimer(t.liste);
    print('   refus du système : parties ${b.nombre}, restées ${b.restees}, galerie ${g.contenu.length}');
  }
  // Une copie effacée pour de bon, l'autre pas encore triée, puis l'oubli. Le
  // reste de la galerie apparaît ensuite, pour réapprendre avant de la revoir.
  for (final oubli in [false, true]) {
    const cap = TypePhoto.capture;
    final g = G([ph(30, 0, type: cap), ph(30, 1, type: cap)]), m = M();
    Future<Tri> lancer() async {
      final t = Tri(g, m, hasard: Random(1), horloge: () => DateTime(2026, 6, 1));
      await t.demarrer();
      await calme();
      return t;
    }
    var t = await lancer();
    final jugee = t.courante!;
    t.separer();
    t.choisir(jugee, supprimer: true);
    await t.supprimer(t.liste);
    final e = await t.effacer(t.corbeille);
    if (oubli) t.toutOublier();
    await calme();
    g.contenu.addAll([for (var i = 0; i < 60; i++) if (i != 30) ph(i, 0, type: cap)]);
    t = await lancer();
    var suggeree = false, suggestions = 0;
    while (t.courante != null) {
      if (t.question != null) t.repondre(t.question!, Reponse.oui);
      await calme(3);
      if (t.suggestion != null) { suggestions++; suggeree |= t.courante!.id.startsWith('30-'); }
      t.choisir(t.courante!, supprimer: true);
    }
    print('F. effacées ${e.nombre}, ${oubli ? 'après « Tout oublier »' : 'sans oubli'} : '
        '$suggestions suggestions, dont la dernière copie : $suggeree');
  }
}
