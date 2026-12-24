import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'package:photo_manager/photo_manager.dart';

import 'apprentissage.dart';
import 'codes.dart' as codes;
import 'semblables.dart';

/// Une photo de la galerie, sans dépendance à la bibliothèque utilisée.
class Photo {
  Photo({
    required this.id,
    required this.date,
    required this.largeur,
    required this.hauteur,
    this.type = TypePhoto.autre,
    this.favori = false,
    this.modifiee = 0,
  });

  final String id;
  final DateTime date;
  final int largeur;
  final int hauteur;
  final TypePhoto type;
  final bool favori;

  /// Dernière modification du fichier, en secondes. Hors de l'empreinte, mais
  /// comparée juste avant une suppression : une retouche peut garder la date de
  /// prise de vue et les dimensions.
  final int modifiee;

  /// Change aussi après une retouche, qui garde souvent l'empreinte. Gardée,
  /// comme l'empreinte : comparer des centaines de photos la relit sans cesse.
  late final String version = '$empreinte|$modifiee';

  double get proportions =>
      largeur > 0 && hauteur > 0 ? largeur / hauteur : 3 / 4;

  Map<String, Object> versJson() => {
    'id': id,
    'date': date.millisecondsSinceEpoch,
    'largeur': largeur,
    'hauteur': hauteur,
    'type': type.name,
    'favori': favori,
  };

  /// Nul si les données sont illisibles.
  static Photo? depuisJson(Object? json) => switch (json) {
    {
      'id': final String id,
      'date': final int date,
      'largeur': final int largeur,
      'hauteur': final int hauteur,
      'type': final String type,
      'favori': final bool favori,
    } =>
      Photo(
        id: id,
        date: DateTime.fromMillisecondsSinceEpoch(date),
        largeur: largeur,
        hauteur: hauteur,
        type: TypePhoto.values.asNameMap()[type] ?? TypePhoto.autre,
        favori: favori,
      ),
    _ => null,
  };

  /// Android peut réattribuer un identifiant quand sa base est reconstruite.
  /// Un choix enregistré n'est donc repris que si toute l'empreinte correspond.
  ///
  /// Gardée après le premier calcul : chaque enregistrement relit l'empreinte
  /// de toutes les photos triées.
  late final String empreinte =
      '$id|${date.millisecondsSinceEpoch}|${largeur}x$hauteur';
}

/// Où est une photo, d'après le système.
enum Lieu {
  galerie,

  /// Dans la galerie, mais plus la même que celle montrée.
  changee,
  corbeille,

  /// Introuvable : effacée, ou bien hors d'accès (carte SD, accès partiel).
  absente,

  /// La lecture a échoué. Ne permet de conclure à rien.
  inconnu,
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

  /// Efface les copies réduites gardées par l'application. Sans cela, l'aperçu
  /// d'une photo supprimée définitivement resterait dans son cache.
  Future<void> oublierApercus();

  /// Vrai si la photo montre un code QR ou un code-barres. Lève une exception
  /// si l'on ne peut pas le savoir. Tout se passe sur le téléphone.
  Future<bool> contientUnCode(Photo photo);

  /// Résumé de l'image pour la comparer à d'autres. Lève une exception si
  /// l'image est illisible.
  Future<Signature> signature(Photo photo);

  Future<Lieu> lieu(Photo photo);

  /// Remet dans la galerie des photos de la corbeille, avec confirmation.
  Future<Set<String>> restaurer(List<Photo> lot);

  /// IRRÉVERSIBLE. Efface des photos de la corbeille, avec confirmation.
  Future<Set<String>> effacer(List<Photo> lot);

  /// Demande au système de mettre [lot] à la corbeille, avec sa confirmation.
  /// Rend les identifiants acceptés ; vide si la personne refuse.
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot);
}

/// Largeur, hauteur et couleurs RGBA.
typedef _Pixels = (int, int, Uint8List);

class GalerieTelephone implements Galerie {
  static const _option = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.image,
      mediaLocation: false,
    ),
  );

  /// Une grande galerie est lue par pages, pour borner chaque réponse du système.
  static const _page = 2000;

  /// Les photos chargées, sous la forme attendue par la bibliothèque.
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
    // Par identifiant : si la galerie change entre deux pages, une photo peut
    // apparaître dans les deux.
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
    modifiee: e.modifiedDateSecond ?? 0,
  );

  @override
  Future<int> poids(Photo photo) async =>
      await _entites[photo.id]?.fileSize ?? 0;

  /// Les dernières grandes images, pour que la carte du dessous passe dessus
  /// sans clignoter.
  final _recentes = <String, Uint8List>{};

  @override
  Future<Uint8List?> miniature(Photo photo, int cotePx) {
    final cle = '${photo.version}|$cotePx';
    final connue = _recentes[cle];
    // Réponse immédiate : un vrai Future laisserait un cadre vide à l'écran.
    if (connue != null) return SynchronousFuture(connue);
    return _lireMiniature(photo, cotePx).then((octets) {
      if (octets != null && cotePx >= 1000) {
        _recentes[cle] = octets;
        if (_recentes.length > 6) _recentes.remove(_recentes.keys.first);
      }
      return octets;
    });
  }

  @override
  Future<void> oublierApercus() async {
    _recentes.clear();
    await PhotoManager.clearFileCache();
  }

  Future<Uint8List?> _lireMiniature(Photo photo, int cotePx) async {
    // On demande une image aux proportions de la photo, jamais recadrée.
    final p = photo.proportions;
    final taille = p >= 1
        ? ThumbnailSize(cotePx, math.max(1, (cotePx / p).round()))
        : ThumbnailSize(math.max(1, (cotePx * p).round()), cotePx);
    // Une photo de la corbeille n'est plus dans la liste chargée.
    final entite = _entites[photo.id] ?? await AssetEntity.fromId(photo.id);
    return entite?.thumbnailDataWithSize(taille, quality: 90);
  }

  /// Assez pour lire un code, sans analyser l'image entière.
  static const _petitCote = 800;
  static const _grandCoteMax = 5000;

  @override
  Future<bool> contientUnCode(Photo photo) async {
    final petit = math.min(photo.largeur, photo.hauteur);
    final grand = math.max(photo.largeur, photo.hauteur);
    if (petit <= 0) throw StateError('dimensions inconnues');
    final cote = (grand * math.min(1, _petitCote / petit)).round();
    if (cote > _grandCoteMax) throw StateError('capture trop longue');
    return compute(_chercherCode, await _pixels(photo, cote));
  }

  static bool _chercherCode(_Pixels i) =>
      codes.contientUnCode(i.$1, i.$2, codes.luminancesDepuisRgba(i.$3));

  @override
  Future<Signature> signature(Photo photo) async =>
      compute(_resumer, await _pixels(photo, 512));

  static Signature _resumer(_Pixels i) =>
      Signature.depuisRgba(i.$1, i.$2, i.$3);

  /// À confier ensuite à un autre fil, pour que les gestes restent fluides.
  Future<_Pixels> _pixels(Photo photo, int cote) async {
    final octets = await _lireMiniature(photo, cote);
    if (octets == null) throw StateError('aperçu impossible');
    final codec = await ui.instantiateImageCodec(octets);
    final ui.Image image;
    try {
      image = (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
    final largeur = image.width, hauteur = image.height;
    final ByteData? rgba;
    try {
      rgba = await image.toByteData();
    } finally {
      image.dispose();
    }
    if (rgba == null) throw StateError('pixels illisibles');
    return (largeur, hauteur, rgba.buffer.asUint8List());
  }

  @override
  Future<Lieu> lieu(Photo photo) async {
    final AssetEntity? entite;
    try {
      entite = await _relire(photo);
    } on Object catch (e) {
      // Notamment une entrée sans fichier, qui ferait échouer toute une demande.
      debugPrint('Photo illisible : $e');
      return Lieu.inconnu;
    }
    if (entite == null) return Lieu.absente;
    final trouvee = _photo(entite);
    if (entite.isTrashed) {
      return trouvee.empreinte == photo.empreinte
          ? Lieu.corbeille
          : Lieu.absente;
    }
    return trouvee.empreinte == photo.empreinte &&
            trouvee.modifiee == photo.modifiee
        ? Lieu.galerie
        : Lieu.changee;
  }

  /// Relit la photo dans la base du système. Lève une exception si la lecture
  /// échoue, contrairement à `AssetEntity.fromId` qui la cache.
  Future<AssetEntity?> _relire(Photo photo) => AssetEntity(
    id: photo.id,
    typeInt: AssetType.image.index,
    width: photo.largeur,
    height: photo.hauteur,
  ).obtainForNewProperties();

  Future<List<AssetEntity>> _enCorbeille(List<Photo> lot) async => [
    for (final photo in lot)
      if (await lieu(photo) == Lieu.corbeille) ?await _relire(photo),
  ];

  @override
  Future<Set<String>> restaurer(List<Photo> lot) async {
    final entites = await _enCorbeille(lot);
    if (entites.isEmpty) return {};
    for (final e in entites) {
      _entites[e.id] = e;
    }
    return (await PhotoManager.editor.android.restoreFromTrash(
      entites,
    )).toSet();
  }

  @override
  Future<Set<String>> effacer(List<Photo> lot) async {
    // Seules des photos déjà à la corbeille peuvent être effacées pour de bon.
    final entites = await _enCorbeille(lot);
    if (entites.isEmpty) return {};
    return (await PhotoManager.editor.deleteWithIds([
      for (final e in entites) e.id,
    ])).toSet();
  }

  @override
  Future<Set<String>> mettreALaCorbeille(List<Photo> lot) async {
    final entites = [for (final photo in lot) ?_entites[photo.id]];
    if (entites.isEmpty) return {};
    return (await PhotoManager.editor.android.moveToTrash(entites)).toSet();
  }
}
