// Rejoue la logique de la version 0.2.1 (0519d45) avec une fausse galerie.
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
  for (final cas in ['corbeille', 'effacée', 'effacée puis relance']) {
    final g = G([ph(0, 0), ph(0, 1), ph(1, 0)]), m = M();
    var t = await ouvrir(g, m);
    await toutGrouper(t);
    await t.supprimer(t.liste);
    if (cas != 'corbeille') await t.effacer(t.corbeille);
    if (cas.endsWith('relance')) t = await ouvrir(g, m);
    final a = g.contenu.firstWhere((p) => p.id == '0-0');
    t.changer(a, supprimer: true);
    print('G. copie $cas, puis photo gardée à supprimer : avertissement ${t.dernieresDeLeurGroupe(t.liste).length == 1}');
  }
  for (final oubli in ['aucun', 'type', 'tout']) {
    const cap = TypePhoto.capture;
    final g = G([ph(30, 0, type: cap), ph(30, 1, type: cap)]), m = M();
    var jour = DateTime(2026, 6, 1);
    Future<Tri> lancer() async {
      final t = Tri(g, m, hasard: Random(1), horloge: () => jour);
      await t.demarrer();
      await calme();
      return t;
    }
    var t = await lancer();
    final jugee = t.courante!;
    t.separer();
    t.choisir(jugee, supprimer: true);
    await t.supprimer(t.liste);
    if (oubli == 'type') t.oublier(cap);
    if (oubli == 'tout') t.toutOublier();
    await calme();
    g.bac.clear(); // Android a vidé sa corbeille
    jour = DateTime(2026, 8, 15);
    g.contenu.addAll([for (var i = 0; i < 60; i++) if (i != 30) ph(i, 0, type: cap)]);
    t = await lancer();
    var suggeree = false, n = 0;
    while (t.courante != null) {
      if (t.question != null) t.repondre(t.question!, Reponse.oui);
      await calme(3);
      if (t.suggestion != null) { n++; suggeree |= t.courante!.id.startsWith('30-'); }
      t.choisir(t.courante!, supprimer: true);
    }
    print('H. corbeille vidée par Android, 75 jours, oubli $oubli : $n suggestions, dont la dernière copie $suggeree');
  }
}
