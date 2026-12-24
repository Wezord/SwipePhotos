// Rejoue la logique de la version 0.3.2 (a66798d) avec une fausse galerie.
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
    await Future.delayed(const Duration(milliseconds: 2500));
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

void main() async {
  // Une rafale de 14 : le premier groupe s'arrête à 12, deux photos suivent.
  for (final definitif in [false, true]) {
    final g = G([for (var c = 0; c < 14; c++) ph(0, c), for (var i = 1; i < 6; i++) ph(i, 0)]), m = M();
    final t = await ouvrir(g, m);
    await calme(100);
    while (!t.courante!.id.startsWith('0-')) { t.choisir(t.courante!, supprimer: false); await calme(5); }
    final un = t.groupe!;
    t.choisirGroupe(un, {un.first.id});
    await t.supprimer(t.liste);
    if (definitif) await t.effacer(t.corbeille);
    while (t.courante != null && !t.courante!.id.startsWith('0-')) { t.choisir(t.courante!, supprimer: false); await calme(5); }
    await calme(100);
    final deux = t.groupe;
    final absentes = [for (final p in deux ?? <Photo>[]) if (!g.contenu.any((x) => x.id == p.id)) p];
    print('I. ${definitif ? 'effacées' : 'à la corbeille'} : 1er groupe ${un.length}, 2e groupe ${deux?.length}, dont déjà supprimées ${absentes.length}');
    if (deux == null) continue;
    try {
      t.choisirGroupe(deux, {if (absentes.isNotEmpty) absentes.first.id});
      await calme();
      print('   on garde une photo déjà supprimée : mémoire en panne ${t.memoireEnPanne}, corbeille ${t.corbeille.length}');
      final b = await t.supprimer(t.liste);
      print('   puis supprimer : parties ${b.nombre}, retenues ${b.dernieres}, introuvables ${b.introuvables}, '
          'panne ${b.memoireEnPanne}, rafale encore en galerie ${g.contenu.where((p) => p.id.startsWith('0-')).length}');
    } on Object catch (e) { print('   ERREUR $e'); }
    try { t.liste; print('   liste lisible'); } on Object catch (e) { print('   liste : $e'); }
    try { t.gardees; print('   gardées lisibles'); } on Object catch (e) { print('   gardées : $e'); }
    await calme();
    print('   nouvel enregistrement réussi ${await t.reessayer()}');
  }
  {
    final g = G([for (var i = 0; i < 620; i++) vid(i)])..media = Media.video, m = M();
    var t = await ouvrir(g, m);
    while (t.courante != null) { t.choisir(t.courante!, supprimer: true); }
    t.changer(t.liste.first, supprimer: false);
    final gardee = t.gardees.single;
    g.refuse = true;
    final r = await t.supprimer(t.liste);
    g.refuse = false;
    print('J. 619 vidéos, refus : parties ${r.nombre}, déjà supprimé ${t.dejaSupprime}');
    final b = await t.supprimer(t.liste);
    t = await ouvrir(g, m);
    print('   accord : lots ${g.lots}, parties ${b.nombre}, gardée présente ${g.contenu.single.id == gardee.id}, relance : corbeille ${t.corbeille.length}, toutes vidéos ${t.corbeille.every((p) => p.estVideo)}, déjà supprimé ${t.dejaSupprime}');
  }
  for (final relance in [false, true]) {
    final g = G([ph(0, 0), ph(0, 1), ph(0, 2), ph(1, 0)]), m = M();
    var t = await ouvrir(g, m);
    await toutGrouper(t);
    await t.supprimer(t.liste);
    if (relance) t = await ouvrir(g, m);
    final n = await t.restaurer([t.corbeille.first]);
    final reprise = t.gardees.where((p) => p.id != '0-0' && p.id != '1-0').single;
    // La première gardée disparaît : la photo reprise suffit comme copie.
    t.changer(t.gardees.firstWhere((p) => p.id == '0-0'), supprimer: true);
    final averti = t.dernieresDeLeurGroupe(t.liste).length;
    await t.supprimer(t.liste);
    t.changer(reprise, supprimer: true);
    final averti2 = t.dernieresDeLeurGroupe(t.liste).length;
    await calme();
    final t2 = await ouvrir(g, m);
    print('K. reprise${relance ? ' après relance' : ''} : $n, gardée, supprimable de nouveau ${t2.aSupprimer(reprise)}, '
        'corbeille ${t2.corbeille.length}, avertissement avec elle $averti, sans elle $averti2');
  }
  {
    final g = G([for (var i = 0; i < 6; i++) ph(i, 0)]), m = M();
    var t = await ouvrir(g, m);
    while (t.courante != null) { t.choisir(t.courante!, supprimer: true); }
    await t.supprimer(t.liste.take(3).toList());
    // Reprise ailleurs, puis lecture impossible au démarrage suivant.
    g.contenu.addAll(g.bac); g.bac.clear(); g.muette = true;
    t = await ouvrir(g, m);
    final cachees = t.corbeille.length, choix = t.liste.length;
    g.muette = false;
    t = await ouvrir(g, m);
    print('L. lecture ratée : $cachees suivies comme à la corbeille, $choix choix intacts ; ensuite gardées ${t.gardees.length}, à supprimer ${t.liste.length}');
  }
  {
    final g = G([vid(0), vid(1)])..media = Media.video, m = M();
    var t = await ouvrir(g, m);
    final v = t.courante!;
    t.noterLecture(v, reussie: false);
    t.choisir(v, supprimer: true);
    await t.supprimer(t.liste);
    t = await ouvrir(g, m);
    final rappel = t.illisible(t.corbeille.single);
    t.noterLecture(v, reussie: true); await calme();
    t = await ouvrir(g, m);
    print('M. vidéo illisible : rappel à la corbeille après relance $rappel, après une lecture réussie ${t.illisible(v)}');
  }
  // Poids lents : on trie pendant que les suivantes se rangent.
  int reel(String id) => 100 + int.parse(id.substring(1).split('-')[0]) * 37 % 16;
  for (final partiels in [false, true]) {
    final g = G([for (var i = 0; i < 16; i++) vid(i)])..media = Media.video..lent = reel, m = M();
    if (partiels) g.connus = {for (var i = 0; i < 8; i++) 'v$i-0': reel('v$i-0')};
    final debut = Stopwatch()..start();
    final t = await ouvrir(g, m);
    final ouverte = debut.elapsedMilliseconds;
    final choisie = t.courante!;
    t.choisir(choisie, supprimer: true);
    final passee = t.courante!;
    t.passer();
    final ecran = t.courante!, dessous = t.suivante!;
    await calme(1200);
    final stable = t.courante!.id == ecran.id && t.suivante!.id == dessous.id;
    final refusee = !t.choisir(dessous, supprimer: true);
    final suite = [for (final p in t.prochaines(20).skip(2)) t.poidsConnu(p)!];
    final range = [for (var i = 1; i < suite.length - 1; i++) suite[i - 1] >= suite[i]].every((x) => x);
    var derniere = '', vues = 1;
    while (t.courante != null) { derniere = t.courante!.id; vues++; t.choisir(t.courante!, supprimer: false); }
    print('N. poids ${partiels ? 'à moitié connus' : 'inconnus'} : ouverte en $ouverte ms, écran stable $stable, '
        'choix sur une autre vidéo refusé $refusee, suite rangée $range, passée en dernier ${derniere == passee.id}, '
        'vues $vues, à supprimer ${t.liste.map((p) => p.id).toList()} attendu [${choisie.id}]');
  }
  {
    final g = G([vid(0), vid(1)])..media = Media.video..connus = {'v0-0': 700, 'v1-0': 300}, m = M();
    var t = await ouvrir(g, m);
    while (t.courante != null) { t.choisir(t.courante!, supprimer: true); }
    await t.supprimer(t.liste);
    final avantEffacer = t.octetsLiberes;
    await t.effacer([t.corbeille.first]);
    final un = t.octetsLiberes;
    t = await ouvrir(g, m);
    await t.effacer(t.corbeille);
    final deux = t.octetsLiberes;
    g.refuse2 = true;
    t = await ouvrir(g, m);
    print('O. libéré : à la corbeille $avantEffacer, première fois $un, puis total $deux, total sans accès ${t.octetsLiberes}');
  }
}
