import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'apparence.dart';
import 'galerie.dart';
import 'image_photo.dart';

/// Règle du geste, tirée de la fiche design : 95 px, ou un mouvement rapide
/// d'au moins 36 px. Rend -1 (supprimer), 1 (garder) ou 0 (la photo revient).
int sensDuGeste(double dx, double vitesse) {
  final rapide = vitesse.abs() > 450;
  // Un retour rapide vers le centre est un changement d'avis.
  if (rapide && vitesse.sign != dx.sign) return 0;
  return dx.abs() > 95 || (rapide && dx.abs() > 36) ? dx.sign.toInt() : 0;
}

double angleDuGeste(double dx) => dx / 22 * math.pi / 180;

/// Les doigts posés sur une zone.
class Doigts {
  var _poses = 0;

  /// Deux doigts, ou un geste que le téléphone interrompt, ne choisissent
  /// jamais. Il faut tout relâcher pour que le geste suivant le puisse.
  bool unSeul = true;
}

class CompteDoigts extends StatelessWidget {
  const CompteDoigts(this.doigts, {super.key, required this.child});
  final Doigts doigts;
  final Widget child;

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => doigts.unSeul = ++doigts._poses == 1,
    onPointerUp: (_) => doigts._poses--,
    onPointerCancel: (_) => doigts
      .._poses -= 1
      ..unSeul = false,
    child: child,
  );
}

/// Une zone à faire glisser : à gauche pour supprimer, à droite pour garder. Le
/// geste peut commencer n'importe où dedans, même à côté de la photo.
///
/// Le choix est donné au moment où le doigt se lève, avant l'animation : aucun
/// autre bouton ne peut s'intercaler.
class Glissable extends StatefulWidget {
  const Glissable({
    super.key,
    required this.quandChoisi,
    required this.builder,
    this.doigts,
  });

  /// À partager entre des zones voisines, sous un même [CompteDoigts].
  final Doigts? doigts;

  final void Function(Offset depart, {required bool supprimer}) quandChoisi;
  final Widget Function(BuildContext context, Offset position) builder;

  @override
  State<Glissable> createState() => _GlissableState();
}

class _GlissableState extends State<Glissable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _retour =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      )..addListener(
        () => setState(
          () => _position = Offset.lerp(
            _depart,
            Offset.zero,
            Curves.easeOut.transform(_retour.value),
          )!,
        ),
      );
  Offset _position = Offset.zero;
  Offset _depart = Offset.zero;
  late final Doigts _doigts = widget.doigts ?? Doigts();

  @override
  void dispose() {
    _retour.dispose();
    super.dispose();
  }

  void _revenir() {
    _depart = _position;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _position = Offset.zero);
    } else {
      _retour.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) => widget.doigts != null
      ? _gestes(context)
      : CompteDoigts(_doigts, child: _gestes(context));

  Widget _gestes(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    // Deux doigts écartés, c'est vouloir agrandir, jamais choisir.
    onScaleStart: (_) => _retour.stop(),
    onScaleUpdate: (d) {
      if (!_doigts.unSeul) {
        if (_position != Offset.zero) setState(() => _position = Offset.zero);
        return;
      }
      setState(
        () => _position += Offset(
          d.focalPointDelta.dx,
          d.focalPointDelta.dy * .35,
        ),
      );
    },
    onScaleEnd: (d) {
      final sens = !_doigts.unSeul
          ? 0
          : sensDuGeste(_position.dx, d.velocity.pixelsPerSecond.dx);
      final depart = _position;
      _revenir(); // sans effet visible si la carte est remplacée
      if (sens != 0) {
        widget.quandChoisi(depart, supprimer: sens < 0);
      }
    },
    child: widget.builder(context, _position),
  );
}

/// La photo à trier. Toute la place autour, [marge] comprise, sert au geste ;
/// seul un appui sur la photo elle-même l'ouvre.
class Carte extends StatelessWidget {
  const Carte({
    super.key,
    required this.galerie,
    required this.photo,
    required this.quandChoisi,
    required this.quandTouchee,
    this.marge = EdgeInsets.zero,
  });

  final Galerie galerie;
  final Photo photo;
  final EdgeInsets marge;

  /// Pour l'agrandir, ou lire la vidéo.
  final VoidCallback quandTouchee;
  final void Function(Photo photo, Offset depart, {required bool supprimer})
  quandChoisi;

  @override
  Widget build(BuildContext context) => Glissable(
    quandChoisi: (depart, {required supprimer}) =>
        quandChoisi(photo, depart, supprimer: supprimer),
    builder: (_, position) => Padding(
      padding: marge,
      child: GestureDetector(
        onTap: quandTouchee,
        child: _CarteDeplacee(galerie, photo, position),
      ),
    ),
  );
}

/// La croix ou le cercle qui se dessine à mesure du geste.
Widget? marqueDuGeste(double dx) => dx.abs() < 4
    ? null
    : CustomPaint(
        painter: Crayon(croix: dx < 0, trace: math.min(1, dx.abs() / 105)),
      );

class _CarteDeplacee extends StatelessWidget {
  const _CarteDeplacee(this.galerie, this.photo, this.position);

  final Galerie galerie;
  final Photo photo;
  final Offset position;

  @override
  Widget build(BuildContext context) {
    final dx = position.dx;
    return Transform.translate(
      offset: position,
      child: Transform.rotate(
        angle: angleDuGeste(dx),
        child: PhotoEncadree(
          galerie: galerie,
          photo: photo,
          marque: marqueDuGeste(dx),
        ),
      ),
    );
  }
}

/// La photo déjà choisie qui quitte l'écran. Décorative, elle ne reçoit rien.
class CarteQuiPart extends StatelessWidget {
  const CarteQuiPart({
    super.key,
    required this.galerie,
    required this.photo,
    required this.depart,
    required this.supprimer,
    required this.quandPartie,
  });

  final Galerie galerie;
  final Photo photo;
  final Offset depart;
  final bool supprimer;
  final VoidCallback quandPartie;

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.sizeOf(context).width;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: TweenAnimationBuilder(
          tween: Tween(
            begin: depart,
            end: Offset((supprimer ? -1 : 1) * large * 1.4, 40),
          ),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeIn,
          onEnd: quandPartie,
          builder: (_, position, _) => _CarteDeplacee(galerie, photo, position),
        ),
      ),
    );
  }
}

class PhotoEncadree extends StatelessWidget {
  const PhotoEncadree({
    super.key,
    required this.galerie,
    required this.photo,
    this.marque,
  });

  final Galerie galerie;
  final Photo photo;
  final Widget? marque;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: photo.proportions,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 24,
                  offset: Offset(0, 10),
                ),
              ],
            ),
            child: ImagePhoto(galerie, photo, cote: 1440),
          ),
          if (photo.duree case final d? when marque == null) SignesVideo(d),
          if (marque != null)
            Center(
              child: FractionallySizedBox(
                widthFactor: .64,
                heightFactor: .64,
                child: Center(
                  child: AspectRatio(aspectRatio: 1, child: marque),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Les marques du crayon bicolore : une croix rouge ou un cercle bleu.
class Crayon extends CustomPainter {
  const Crayon({required this.croix, required this.trace});

  final bool croix;
  final double trace;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final traits = croix
        ? [
            Path()
              ..moveTo(14, 17)
              ..cubicTo(34, 38, 60, 62, 87, 84),
            Path()
              ..moveTo(85, 13)
              ..cubicTo(62, 36, 38, 62, 13, 88),
          ]
        : [
            Path()
              ..moveTo(66, 13)
              ..cubicTo(36, 3, 9, 24, 9, 52)
              ..cubicTo(9, 78, 32, 93, 55, 91)
              ..cubicTo(80, 88, 93, 68, 90, 45)
              ..cubicTo(87, 24, 68, 9, 42, 14),
          ];
    for (final (couleur, epaisseur) in [
      (Colors.white, 11.0),
      (croix ? const Color(0xFFDC2A1E) : const Color(0xFF2354DD), 6.5),
    ]) {
      final pinceau = Paint()
        ..color = couleur
        ..strokeWidth = epaisseur
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final (i, trait) in traits.indexed) {
        final part = (trace * traits.length - i).clamp(0.0, 1.0);
        if (part == 0) continue;
        for (final m in trait.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length * part), pinceau);
        }
      }
    }
  }

  @override
  bool shouldRepaint(Crayon a) => a.croix != croix || a.trace != trace;
}

/// Une petite marque fixe, pour les boutons et les grilles.
class Marque extends StatelessWidget {
  const Marque({super.key, required this.croix, this.couleur});

  final bool croix;
  final Color? couleur;

  @override
  Widget build(BuildContext context) => Icon(
    croix ? Icons.close : Icons.circle_outlined,
    color: couleur ?? (croix ? rouge : bleu),
  );
}
