import 'dart:math' as math;
import 'package:flutter/foundation.dart';

import 'package:photo_manager/photo_manager.dart';

import 'apprentissage.dart';

/// Une photo de la galerie, sans dépendance à la bibliothèque utilisée.
class Photo {
  const Photo({
    required this.id,
    required this.date,
    required this.largeur,
    required this.hauteur,
    this.type = TypePhoto.autre,
    this.favori = false,
  });

  final String id;
  final DateTime date;
  final int largeur;
  final int hauteur;
  final TypePhoto type;
  final bool favori;

  double get proportions =>
      largeur > 0 && hauteur > 0 ? largeur / hauteur : 3 / 4;

  /// Android peut réattribuer un identifiant quand sa base est reconstruite.
  /// Un choix enregistré n'est donc repris que si toute l'empreinte correspond.
  String get empreinte =>
      '$id|${date.millisecondsSinceEpoch}|${largeur}x$hauteur';
}

enum Acces { refuse, partiel, complet }

/// Tout accès à la galerie passe par ici, pour pouvoir tester sans téléphone
/// et changer de bibliothèque.
abstract class Galerie {
  Future<Acces> acces();
  Future<Acces> demanderAcces();
  Future<void> choisirPhotos();
  Future<void> ouvrirReglages();

  /// Toutes les photos visibles, de la plus récente à la plus ancienne.
  Future<List<Photo>> photos();
  Future<int> poids(Photo photo);
  Future<Uint8List?> miniature(Photo photo, int cotePx);

  /// Vrai si la photo est toujours là, lisible, et n'a pas changé.
  Future<bool> intacte(Photo photo);

  /// Vrai si la photo n'est plus dans la galerie, corbeille mise à part.
  Future<bool> partie(Photo photo);

  /// Demande au système de mettre [lot] à la corbeille, avec sa confirmation.
  /// Rend les identifiants acceptés ; vide si la personne refuse.
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot);
}

class GalerieTelephone implements Galerie {
  static const _option = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.image,
      mediaLocation: false,
    ),
  );
  static const _page = 2000;

  final _entites = <String, AssetEntity>{};

  Acces _lire(PermissionState etat) => switch (etat) {
    PermissionState.authorized => Acces.complet,
    PermissionState.limited => Acces.partiel,
    _ => Acces.refuse,
  };

  @override
  Future<Acces> acces() async =>
      _lire(await PhotoManager.getPermissionState(requestOption: _option));

  @override
  Future<Acces> demanderAcces() async =>
      _lire(await PhotoManager.requestPermissionExtend(requestOption: _option));

  @override
  Future<void> choisirPhotos() =>
      PhotoManager.presentLimited(type: RequestType.image);

  @override
  Future<void> ouvrirReglages() => PhotoManager.openSetting();

  @override
  Future<List<Photo>> photos() async {
    final filtre = FilterOptionGroup(
      imageOption: const FilterOption(
        sizeConstraint: SizeConstraint(ignoreSize: true),
      ),
      createTimeCond: DateTimeCond.def().copyWith(ignore: true),
      orders: const [OrderOption()],
    );
    final total = await PhotoManager.getAssetCount(
      type: RequestType.image,
      filterOption: filtre,
    );
    final trouvees = <String, AssetEntity>{};
    for (var debut = 0; debut < total; debut += _page) {
      final page = await PhotoManager.getAssetListRange(
        start: debut,
        end: math.min(debut + _page, total),
        type: RequestType.image,
        filterOption: filtre,
      );
      for (final entite in page) {
        trouvees[entite.id] = entite;
      }
    }
    _entites
      ..clear()
      ..addAll(trouvees);
    // Le système trie par date d'ajout, l'écran montre la date de prise de vue.
    return trouvees.values.map(_photo).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  static Photo _photo(AssetEntity e) => Photo(
    id: e.id,
    date: e.createDateTime,
    largeur: e.orientatedWidth,
    hauteur: e.orientatedHeight,
    type: typeDepuisDossier(e.relativePath),
    favori: e.isFavorite,
  );

  @override
  Future<int> poids(Photo photo) async =>
      await _entites[photo.id]?.fileSize ?? 0;

  /// Les dernières grandes images, pour que la carte du dessous passe dessus
  /// sans clignoter.
  final _recentes = <String, Uint8List>{};

  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) {
    final cle = '${photo.empreinte}|$cotePx';
    final connue = _recentes[cle];
    if (connue != null) return SynchronousFuture(connue);
    return _lireMiniature(photo, cotePx).then((octets) {
      if (octets != null && cotePx >= 1000) {
        _recentes[cle] = octets;
        if (_recentes.length > 6) _recentes.remove(_recentes.keys.first);
      }
      return octets;
    });
  }

  Future<Uint8List?> _lireMiniature(Photo photo, int cotePx) async {
    // On demande une image aux proportions de la photo, jamais recadrée.
    final p = photo.proportions;
    final taille = p >= 1
        ? ThumbnailSize(cotePx, math.max(1, (cotePx / p).round()))
        : ThumbnailSize(math.max(1, (cotePx * p).round()), cotePx);
    return _entites[photo.id]?.thumbnailDataWithSize(taille, quality: 90);
  }

  @override
  Future<bool> intacte(Photo photo) async {
    // Rend nul si le fichier manque : une seule entrée sans fichier ferait
    // échouer toute la demande.
    final entite = await AssetEntity.fromId(photo.id);
    return entite != null &&
        !entite.isTrashed &&
        _photo(entite).empreinte == photo.empreinte;
  }

  @override
  Future<bool> partie(Photo photo) async =>
      !await PhotoManager.plugin.assetExistsWithId(photo.id);

  @override
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot) async {
    final entites = [
      for (final photo in lot)
        if (_entites[photo.id] case final entite?) entite,
    ];
    if (entites.isEmpty) return {};
    return (await PhotoManager.editor.android.moveToTrash(entites)).toSet();
  }
}
