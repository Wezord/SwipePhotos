import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'apparence.dart' as apparence;
import 'galerie.dart';
import 'langues/textes.dart';

/// Affiche une photo entière, à la taille demandée en pixels.
class ImagePhoto extends StatefulWidget {
  const ImagePhoto(
    this.galerie,
    this.photo, {
    super.key,
    required this.cote,
    this.quandAffichee,
  });

  final Galerie galerie;
  final Photo photo;
  final int cote;

  /// Appelé quand l'image est vraiment à l'écran, jamais pour un aperçu raté.
  final VoidCallback? quandAffichee;

  @override
  State<ImagePhoto> createState() => _ImagePhotoState();
}

class _ImagePhotoState extends State<ImagePhoto> {
  late Future<Uint8List?> _octets = _charger();

  Future<Uint8List?> _charger() =>
      widget.galerie.miniature(widget.photo, widget.cote);

  @override
  void didUpdateWidget(ImagePhoto ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.photo.version != widget.photo.version ||
        ancien.cote != widget.cote) {
      _octets = _charger();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _octets,
    builder: (context, s) {
      final fond = Theme.of(context).colorScheme.surfaceContainerHighest;
      final octets = s.data;
      if (octets != null) {
        return Image.memory(
          octets,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          frameBuilder: (_, image, cadre, _) {
            // Pas de cadre : image encore en cours de décodage. L'appel attend
            // la fin du dessin, car il peut reconstruire l'écran. Il se répète
            // à chaque reconstruction : à l'appelant de l'ignorer.
            if (cadre != null && widget.quandAffichee != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) widget.quandAffichee!();
              });
            }
            return image;
          },
          errorBuilder: (_, _, _) => _illisible(fond),
        );
      }
      return s.connectionState == ConnectionState.done
          ? _illisible(fond)
          : ColoredBox(color: fond, child: const SizedBox.expand());
    },
  );

  Widget _illisible(Color fond) => ColoredBox(
    color: fond,
    // Au-dessus du triangle de lecture d'une vidéo.
    child: Align(
      alignment: widget.photo.estVideo
          ? const Alignment(0, -.6)
          : Alignment.center,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Text(
          Textes.de(context).apercuImpossible,
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}

/// Un triangle de lecture et la durée, sur l'image d'une vidéo.
class SignesVideo extends StatelessWidget {
  const SignesVideo(this.duree, {super.key, this.octets, this.enHaut = false});
  final Duration duree;

  /// Dans une grille, le poids à côté de la durée.
  final int? octets;

  /// Quand un bouton large occupe le bas.
  final bool enHaut;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          children: [
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xB30B0C0D),
                  shape: BoxShape.circle,
                ),
                child: Padding(
                  padding: EdgeInsets.all(10),
                  child: Icon(Icons.play_arrow, color: Colors.white, size: 36),
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: enHaut ? 8 : null,
              bottom: enHaut ? null : 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xB30B0C0D),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  child: Text(
                    [
                      // Certaines vidéos n'annoncent pas leur durée.
                      duree > Duration.zero
                          ? apparence.duree(duree)
                          : apparence.majuscule(t.dureeInconnue),
                      if (octets case final o? when o > 0) t.poids(o),
                    ].join(', '),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La photo en plein écran, avec zoom à deux doigts.
void agrandir(BuildContext context, Galerie galerie, Photo photo) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: apparence.fondPleinEcran,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
        ),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: ImagePhoto(galerie, photo, cote: 2400)),
        ),
      ),
    ),
  );
}
