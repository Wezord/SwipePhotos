// Rejoue les défauts de critique-application-v1.md sur la version 0.1.1, plus N1.
// À placer à côté de tri.dart, galerie.dart, memoire.dart et apprentissage.dart, avec
// ChangeNotifier et debugPrint remplacés par des bouchons, sans GalerieTelephone
// ni MemoireTelephone. Puis : dart run surete_application.dart
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'apprentissage.dart';
import 'galerie.dart';
import 'memoire.dart';
import 'tri.dart';
Photo ph(int i) => Photo(id: '$i', date: DateTime(2026, 1, 28).subtract(Duration(minutes: i)), largeur: 400, hauteur: 300);
class G implements Galerie {
  G(int n) : contenu = [for (var i = 0; i < n; i++) ph(i)];
  List<Photo> contenu; List<Photo> bac = [];
  int demandes = 0; int? bloqueA; bool corbeilleIllisible = false;
  final jamais = Completer<Set<String>>();
  Future<Acces> acces() async => Acces.complet;
  Future<Acces> demanderAcces() async => Acces.complet;
  Future<void> choisirPhotos() async {}
  Future<void> ouvrirReglages() async {}
  Future<List<Photo>> photos() async => [...contenu];
  Future<int> poids(Photo p) async => 1;
  Future<Uint8List?> miniature(Photo p, int c) async => null;
  Future<Lieu> lieu(Photo p) async {
    if (corbeilleIllisible) throw StateError('x');
    if (bac.any((x) => x.empreinte == p.empreinte)) return Lieu.corbeille;
    final x = contenu.where((x) => x.id == p.id).firstOrNull;
    return x == null ? Lieu.absente : x.modifiee == p.modifiee ? Lieu.galerie : Lieu.changee;
  }
  Future<Set<String>> restaurer(List<Photo> l) async => {};
  Future<Set<String>> effacer(List<Photo> l) async => {};
  Future<Set<String>> mettreALaCorbeille(List<Photo> l) async {
    demandes++;
    final s = {for (final p in l) p.id};
    if (demandes == bloqueA) return jamais.future;
    bac.addAll(contenu.where((p) => s.contains(p.id)));
    contenu = contenu.where((p) => !s.contains(p.id)).toList();
    return s;
  }
}
class M implements Memoire {
  String c = '{}', h = 'null', b = 'null'; bool plein = false;
  void v() { if (plein) throw StateError('disque plein'); }
  Future<Map<String, bool>> lire() async => (jsonDecode(c) as Map).cast<String, bool>();
  Future<void> ecrire(Map<String, bool> x) async { v(); c = jsonEncode(x); }
  Future<Object?> lireHabitudes() async => jsonDecode(h);
  Future<void> ecrireHabitudes(Object x) async { v(); h = jsonEncode(x); }
  Future<Object?> lireCorbeille() async => jsonDecode(b);
  Future<void> ecrireCorbeille(Object x) async { v(); b = jsonEncode(x); }
}
Future<void> calme() => Future.delayed(const Duration(milliseconds: 60));
Future<Tri> ouvrir(G g, M m) async { final t = Tri(g, m, hasard: Random(1)); await t.demarrer(); return t; }
void main() async {
  { final g = G(501), m = M(); g.bloqueA = 2; final t = await ouvrir(g, m);
    while (t.courante != null) t.choisir(t.courante!, supprimer: true);
    await calme(); unawaited(t.supprimer(t.liste)); await calme();
    print('1. fermée pendant la 2e demande : ${g.bac.length} photos dans la corbeille du téléphone');
    final t2 = await ouvrir(g, m); print('   au retour, corbeille de l’application : ${t2.corbeille.length}');
    final r = g.bac.removeLast(); g.contenu.add(r); final t3 = await ouvrir(g, m);
    print('   photo restaurée par la galerie du téléphone, de nouveau « à supprimer » : ${t3.liste.any((p) => p.id == r.id)}'); }
  { final g = G(4), m = M(); final t = await ouvrir(g, m);
    t.choisir(t.courante!, supprimer: true); await t.supprimer(t.liste); await calme();
    g.corbeilleIllisible = true; final t2 = await ouvrir(g, m); t2.choisir(t2.courante!, supprimer: false); await calme();
    g.corbeilleIllisible = false; final t3 = await ouvrir(g, m);
    print('2. après une seule lecture ratée : application ${t3.corbeille.length}, téléphone ${g.bac.length}'); }
  { final g = G(4), m = M(); final t = await ouvrir(g, m); final p = t.courante!;
    t.choisir(p, supprimer: true); await calme(); m.plein = true; t.changer(p, supprimer: false); await calme();
    print('3. écriture ratée : gardée à l’écran ${!t.aSupprimer(p)}'); m.plein = false;
    final t2 = await ouvrir(g, m); print('   au lancement suivant, « à supprimer » : ${t2.aSupprimer(t2.liste.firstOrNull ?? p)}'); }
  { final g = G(4), m = M(); final t = await ouvrir(g, m); final p = t.courante!;
    t.choisir(p, supprimer: true); await calme();
    g.contenu = [for (final x in g.contenu) x.id == p.id ? Photo(id: x.id, date: x.date, largeur: 400, hauteur: 300, modifiee: 9) : x];
    final b = await t.supprimer([p]); print('5. retouchée : parties ${b.nombre}, laissées ${b.introuvables}, demandes ${g.demandes}'); }
  { final g = G(4), m = M(); m.plein = true; final t = await ouvrir(g, m); final p = t.courante!;
    t.choisir(p, supprimer: true); await calme(); final b = await t.supprimer(t.liste);
    print('4 bis. mémoire pleine : demandes ${g.demandes}, signalée ${b.memoireEnPanne}'); }
  { final g = G(4), m = M(); final t = await ouvrir(g, m);
    final a = t.courante!; t.choisir(a, supprimer: true); final c = t.courante!; t.choisir(c, supprimer: true); await calme();
    final relues = t.liste; m.plein = true; t.changer(a, supprimer: false); await calme();
    g.contenu = [for (final x in g.contenu) x.id == c.id ? Photo(id: x.id, date: x.date, largeur: 400, hauteur: 300, modifiee: 9) : x];
    await t.supprimer(relues); print('N1. panne puis rechargement par « supprimer » : photo gardée redevenue à supprimer ${t.aSupprimer(a)}');
    m.plein = false; await t.reessayer(); final b = await t.supprimer(relues);
    print('    place retrouvée, nouvel appui : gardée partie à la corbeille ${g.bac.any((x) => x.id == a.id)} (${b.nombre})'); }
  { final g = G(4), m = M(); final t = await ouvrir(g, m); final a = t.courante!;
    t.choisir(a, supprimer: true); await calme(); m.plein = true; t.changer(a, supprimer: false); await calme();
    await t.choisirPhotos(); print('N2. panne puis « Choisir d’autres photos » : ${t.aSupprimer(a)}'); }
  exit0();
}
void exit0() {}
