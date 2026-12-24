import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'apparence.dart';
import 'galerie.dart';
import 'image_photo.dart';

/// Règle du geste, tirée de la fiche design : 95 px, ou un mouvement rapide
/// d'au moins 36 px. Rend -1 (supprimer), 1 (garder) ou 0 (la photo revient).
int sensDuGeste(double dx, double vitesse) {
  final rapide =
      dx.abs() > 36 && vitesse.abs() > 450 && vitesse.sign == dx.sign;
  return dx.abs() > 95 || rapide ? dx.sign.toInt() : 0;
}

/// La photo à trier. Glisser à gauche supprime, à droite garde.
class Carte extends StatefulWidget {
  const Carte({
    super.key,
    required this.galerie,
    required this.photo,
    required this.quandChoisi,
  });

  final Galerie galerie;
  final Photo photo;
  final void Function({required bool supprimer}) quandChoisi;

  @override
  State<Carte> createState() => CarteState();
}

class CarteState extends State<Carte> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(vsync: this);
  Offset _position = Offset.zero;
  Offset _depart = Offset.zero;
  Offset _arrivee = Offset.zero;
  bool _partie = false;

  @override
  void initState() {
    super.initState();
    _animation.addListener(() {
      final t = Curves.easeOut.transform(_animation.value);
      setState(() => _position = Offset.lerp(_depart, _arrivee, t)!);
    });
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  Future<void> _aller(Offset cible, int ms) async {
    _depart = _position;
    _arrivee = cible;
    _animation.duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: ms);
    await _animation.forward(from: 0).orCancel.catchError((_) {});
  }

  /// Appelé par le geste et par les deux boutons.
  Future<void> partir({required bool supprimer}) async {
    if (_partie) return;
    _partie = true;
    HapticFeedback.selectionClick();
    final large = MediaQuery.sizeOf(context).width;
    await _aller(Offset((supprimer ? -1 : 1) * large * 1.4, 40), 240);
    if (mounted) widget.quandChoisi(supprimer: supprimer);
  }

  @override
  Widget build(BuildContext context) {
    final dx = _position.dx;
    final trace = math.min(1.0, dx.abs() / 105);
    return GestureDetector(
      onTap: () => agrandir(context, widget.galerie, widget.photo),
      onPanStart: (_) => _animation.stop(),
      onPanUpdate: (d) {
        if (_partie) return;
        setState(() => _position += Offset(d.delta.dx, d.delta.dy * .35));
      },
      onPanCancel: () {
        if (!_partie) _aller(Offset.zero, 200);
      },
      onPanEnd: (d) {
        if (_partie) return;
        final sens = sensDuGeste(_position.dx, d.velocity.pixelsPerSecond.dx);
        if (sens == 0) {
          _aller(Offset.zero, 200);
        } else {
          partir(supprimer: sens < 0);
        }
      },
      child: Transform.translate(
        offset: _position,
        child: Transform.rotate(
          angle: dx / 22 * math.pi / 180,
          child: PhotoEncadree(
            galerie: widget.galerie,
            photo: widget.photo,
            marque: dx.abs() < 4
                ? null
                : CustomPaint(painter: Crayon(croix: dx < 0, trace: trace)),
          ),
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
