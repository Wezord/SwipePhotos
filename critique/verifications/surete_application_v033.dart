// Rejoue la logique de la version 0.3.3 (b6c8667) avec une fausse galerie.
// Préparation des fichiers : voir l'en-tête de surete_application.dart ; ajouter
// semblables.dart, et listEquals et visibleForTesting au bouchon.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show exit;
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
  @override
  Media media = Media.photo;
  List<Photo> contenu, bac = [];
  final lots = <int>[], effaces = <String>[];
  void Function(int)? apresLot;
  bool refuse = false;
  @override
  Future<Acces> acces() async => refuse2 ? Acces.refuse : Acces.complet;
  @override
  Future<List<Photo>> photos() async => [...contenu]..sort((a, b) => b.date.compareTo(a.date));
  Map<String, int> connus = {};
  int Function(String)? lent; // poids réels, rendus après 2,5 s
  bool refuse2 = false;
  @override
  Future<Map<String, int>> tousLesPoids() async => connus;
  @override
  Future<Map<String, DateTime>> finsDeCorbeille() async => {};
  @override
  Future<int> poids(Photo p) async {
    if (lent == null) return 1;
    await Future.delayed(const Duration(seconds: 30));
    return lent!(p.id);
  }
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
  Future<Lieu> lieu(Photo p) async => muette ? throw StateError('illisible') :
      bac.any((x) => x.id == p.id) ? Lieu.corbeille
      : contenu.any((x) => x.id == p.id) ? Lieu.galerie : Lieu.absente;
  bool muette = false;
  @override
  Future<Set<String>> restaurer(List<Photo> l) async {
    final s = {for (final p in l) p.id};
    contenu.addAll(bac.where((p) => s.contains(p.id)));
    bac.removeWhere((p) => s.contains(p.id));
    return s;
  }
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
  @override
  Future<bool?> lireReponse() async => null;
  @override
  Future<void> ecrireReponse(bool oui) async {}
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

Photo vid(int i) => Photo(id: 'v$i-0', date: DateTime(2026, 1, 28, 0, i), largeur: 400, hauteur: 300, duree: const Duration(seconds: 5));

// Version 0.3.3 (b6c8667) : des fichiers dont le poids n'arrive jamais.
void main() async {
  final g = G([for (var i = 0; i < 600; i++) vid(i)])..media = Media.video..lent = (_) => 1, m = M();
  final t = await ouvrir(g, m);
  while (t.courante != null) { t.choisir(t.courante!, supprimer: true); }
  final gardee = t.liste.last;
  t.changer(gardee, supprimer: false);
  final duree = Stopwatch()..start();
  final b = await t.supprimer(t.liste);
  print('P. 599 vidéos sans poids : supprimées en ${duree.elapsed.inSeconds} s, lots ${g.lots}, parties ${b.nombre}, '
      'restées ${b.restees}, gardée présente ${g.contenu.single.id == gardee.id}, corbeille ${t.corbeille.length}');
  final r = await t.restaurer([t.corbeille.first]);
  final e = await t.effacer(t.corbeille);
  print('   reprise $r, effacées ${e.nombre}, galerie ${g.contenu.length}');
  exit(0);
}
