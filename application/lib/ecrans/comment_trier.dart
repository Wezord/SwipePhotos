import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../carte.dart';
import '../langues/textes.dart';
import '../symbole.dart';
import '../tri.dart';
import 'ranger.dart';

/// Une phrase par option, et deux essais à refaire quand on veut.
class EcranCommentTrier extends StatelessWidget {
  const EcranCommentTrier(this.tri, {super.key});
  final Tri tri;

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    final couleurs = Theme.of(context).colorScheme;
    void essayer({required bool rangement}) => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => EcranEssai(
          rangement: rangement,
          terminer: t.terminer,
          quandFini: () => Navigator.of(context).pop(),
          quandRanger: rangement
              ? () {
                  Navigator.of(context).pop();
                  ouvrirRangement(context, tri);
                }
              : null,
        ),
      ),
    );
    final neutre = FilledButton.styleFrom(
      backgroundColor: couleurs.surfaceContainerHighest,
      foregroundColor: couleurs.onSurface,
    );
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Text(
            t.commentTrier,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 10),
          Text(t.commentTrierAide),
          const SizedBox(height: 14),
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: FilledButton(
                  style: neutre,
                  onPressed: () => essayer(rangement: false),
                  child: Text(t.essaiTrier),
                ),
              ),
              Expanded(
                child: FilledButton(
                  style: neutre,
                  onPressed: () => essayer(rangement: true),
                  child: Text(t.essaiRanger),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          for (final (icone, (titre, texte)) in [
            (const Icone(Dessin.annuler), t.aideAnnuler),
            (const Icone(Dessin.passer), t.aidePasser),
            (const Icone(Dessin.melanger), t.aideMelanger),
            (const Icone(Dessin.periode), t.aidePeriode),
            (const Icone(Dessin.vosPhotos), t.aideSemblables),
            (const Icon(Icons.play_arrow), t.aideVideos),
            (const Icone(Dessin.dossier), t.aideRanger),
            (_marque(context, supprimer: true), t.aideSupprimer),
          ])
            _LigneAide(icone, texte, titre: titre),
          const SizedBox(height: 10),
          Text(t.iaTitre, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 14),
          ..._explicationIa(context),
        ],
      ),
    );
  }
}

/// La même explication dans l'essai et dans « Comment trier ».
List<Widget> _explicationIa(BuildContext context) {
  final t = Textes.de(context);
  return [
    _LigneAide(_marque(context, supprimer: false), t.iaApprend),
    _LigneAide(const Icone(Dessin.vosPhotos), t.iaSignale),
    _LigneAide(_marque(context, supprimer: true), t.iaSeTrompe),
    _LigneAide(const Icon(Icons.smartphone), t.iaSurLeTelephone),
    _LigneAide(const Icone(Dessin.annuler), t.iaArreter),
  ];
}

Widget _marque(BuildContext context, {required bool supprimer}) => Marque(
  supprimer: supprimer,
  couleur: Theme.of(context).colorScheme.onSurface,
  fond: Theme.of(context).colorScheme.surface,
  taille: 24,
);

class _LigneAide extends StatelessWidget {
  const _LigneAide(this.icone, this.texte, {this.titre});
  final Widget icone;
  final String? titre;
  final String texte;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          icone,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (titre case final titre?)
                  Text(titre, style: Theme.of(context).textTheme.titleMedium),
                Text(texte),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

enum _Etape { floue, nette, dossier, bateau, ia, fin }

/// Le geste sur des dessins, sans toucher à la galerie ni aux habitudes. Un
/// geste dans le mauvais sens ne compte pas.
class EcranEssai extends StatefulWidget {
  const EcranEssai({
    super.key,
    required this.terminer,
    required this.quandFini,
    this.rangement = false,
    this.quandRanger,
  });

  /// Le bouton du dernier écran.
  final String terminer;
  final VoidCallback quandFini;

  /// Seulement l'essai du rangement.
  final bool rangement;
  final VoidCallback? quandRanger;

  @override
  State<EcranEssai> createState() => _EcranEssaiState();
}

class _EcranEssaiState extends State<EcranEssai> {
  late var _etape = widget.rangement ? _Etape.dossier : _Etape.floue;
  String _dossier = '';
  bool _erreur = false;
  ({_Etape etape, Offset depart, bool aGauche})? _enVol;

  /// Un deuxième appui trop rapide répondrait au dessin suivant.
  DateTime _dernier = DateTime(0);

  Textes get t => Textes.de(context);

  void _choisir(Offset depart, {required bool aGauche}) {
    if (aGauche != (_etape == _Etape.floue)) {
      return setState(() => _erreur = true);
    }
    HapticFeedback.selectionClick();
    _dernier = DateTime.now();
    setState(() {
      _erreur = false;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _enVol = (etape: _etape, depart: depart, aGauche: aGauche);
      }
      _etape = widget.rangement ? _Etape.fin : _Etape.values[_etape.index + 1];
    });
  }

  void _bouton({required bool aGauche}) {
    final attente = DateTime.now().difference(_dernier).inMilliseconds;
    if (attente >= 0 && attente < 250) return;
    _choisir(Offset.zero, aGauche: aGauche);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      switch (_etape) {
        _Etape.ia => _ia(context),
        _Etape.fin => _fin(context),
        // Cet écran ne défile pas : au-delà, le texte chasserait le dessin.
        _ => MediaQuery.withClampedTextScaling(
          maxScaleFactor: (MediaQuery.sizeOf(context).height / 500).clamp(
            1.3,
            2,
          ),
          child: Builder(
            builder: (context) => Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    _entete(context),
                    if (_etape == _Etape.dossier)
                      Expanded(child: _dossiers(context))
                    else
                      ..._dessin(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      },
      if (_enVol case final v?)
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 72, 18, 200),
            child: Envol(
              key: ObjectKey(v),
              depart: v.depart,
              aGauche: v.aGauche,
              quandPartie: () => setState(() => _enVol = null),
              builder: (position) => _carte(v.etape, position),
            ),
          ),
        ),
    ],
  );

  Widget _entete(BuildContext context) {
    final (titre, numero) = switch (_etape) {
      _Etape.floue => (t.essaiTitre, 1),
      _Etape.nette => (t.essaiTitre, 2),
      _Etape.dossier => (t.essaiRangerTitre, 3),
      _ => (t.versDossier(_dossier), 3),
    };
    final petit = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre, style: petit.titleMedium),
                Text(
                  widget.rangement ? t.dessinSeul : t.dessinDExemple(numero, 3),
                  style: petit.bodySmall,
                ),
              ],
            ),
          ),
          TextButton(onPressed: widget.quandFini, child: Text(t.essaiPasser)),
        ],
      ),
    );
  }

  Widget _phrase((String, String) phrase, [TextAlign? cote]) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '${phrase.$1} ',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: phrase.$2),
      ],
    ),
    textAlign: cote,
  );

  Widget _dossiers(BuildContext context) => Center(
    child: ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(20),
      children: [
        _phrase(t.essaiRangerAide),
        const SizedBox(height: 14),
        for (final nom in t.dossiersDExemple)
          LigneDossier(
            image: const Icone(Dessin.dossier),
            titre: nom,
            action: () => setState(() {
              _dossier = nom;
              _etape = _Etape.bateau;
            }),
          ),
      ],
    ),
  );

  Widget _carte(_Etape etape, Offset position) => Penchee(
    position,
    child: Center(
      child: AspectRatio(
        aspectRatio: 300 / 380,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Paysage(floue: etape == _Etape.floue, mer: etape == _Etape.bateau),
            ?marqueDuGeste(position.dx, rangement: etape == _Etape.bateau),
          ],
        ),
      ),
    ),
  );

  List<Widget> _dessin(BuildContext context) {
    final couleurs = Theme.of(context).colorScheme;
    final rangement = _etape == _Etape.bateau;
    final (consigne, erreur, dessin) = switch (_etape) {
      _Etape.floue => (t.essaiFloue, t.essaiErreurFloue, t.dessinFlou),
      _Etape.nette => (t.essaiNette, t.essaiErreurNette, t.dessinNet),
      _ => (t.essaiVers(_dossier), t.essaiErreurVers(_dossier), t.dessinBateau),
    };
    return [
      Expanded(
        child: Glissable(
          key: ValueKey(_etape),
          quandChoisi: (depart, {required supprimer}) =>
              _choisir(depart, aGauche: supprimer),
          builder: (context, position) => Semantics(
            image: true,
            label: dessin,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: _Invite(
                sens: _etape == _Etape.floue ? -1 : 1,
                position: position,
                builder: (position) => _carte(_etape, position),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
        child: Semantics(
          liveRegion: true,
          child: _phrase(_erreur ? (erreur, '') : consigne, TextAlign.center),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: couleurs.surfaceContainerHighest,
                  foregroundColor: couleurs.onSurface,
                ),
                onPressed: () => _bouton(aGauche: true),
                icon: rangement
                    ? null
                    : Marque(
                        supprimer: true,
                        couleur: couleurs.onSurface,
                        fond: couleurs.surfaceContainerHighest,
                      ),
                label: Text(rangement ? t.laisserIci : t.supprimer),
              ),
            ),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _bouton(aGauche: false),
                icon: rangement
                    ? const Icone(Dessin.dossier)
                    : Marque(
                        supprimer: false,
                        couleur: couleurs.onPrimary,
                        fond: couleurs.primary,
                      ),
                label: Text(rangement ? t.deplacer : t.garder),
              ),
            ),
          ],
        ),
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Center(
          heightFactor: 1,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              rangement ? t.resterait : t.boutonsCommeGeste,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
      ),
    ];
  }

  Widget _page(BuildContext context, String titre, List<Widget> suite) =>
      Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(titre, style: Theme.of(context).textTheme.headlineLarge),
                  const SizedBox(height: 22),
                  ...suite,
                ],
              ),
            ),
          ),
        ),
      );

  Widget _ia(BuildContext context) => _page(context, t.iaTitre, [
    ..._explicationIa(context),
    const SizedBox(height: 8),
    FilledButton(
      onPressed: () => setState(() => _etape = _Etape.fin),
      child: Text(t.continuer),
    ),
  ]);

  Widget _fin(BuildContext context) => _page(context, t.essaiFini, [
    if (!widget.rangement) ...[
      _LigneAide(_marque(context, supprimer: true), t.rappelListe),
      _LigneAide(const Icone(Dessin.annuler), t.rappelAnnuler),
      _LigneAide(const Icone(Dessin.passer), t.rappelPasser),
    ],
    _LigneAide(const Icone(Dessin.dossier), t.rappelRanger),
    if (widget.rangement)
      _LigneAide(_marque(context, supprimer: false), t.rappelRangerVerifier),
    const SizedBox(height: 8),
    if (widget.quandRanger case final ranger?) ...[
      FilledButton(onPressed: ranger, child: Text(t.rangerMesPhotos)),
      TextButton(onPressed: widget.quandFini, child: Text(widget.terminer)),
    ] else
      FilledButton(onPressed: widget.quandFini, child: Text(widget.terminer)),
  ]);
}

/// Le dessin penche une fois du bon côté, puis attend le doigt.
class _Invite extends StatelessWidget {
  const _Invite({
    required this.sens,
    required this.position,
    required this.builder,
  });
  final int sens;
  final Offset position;
  final Widget Function(Offset position) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 1600),
    builder: (_, avance, _) => builder(
      position != Offset.zero || avance < .3
          ? position
          : Offset(math.sin((avance - .3) / .7 * math.pi) * 46 * sens, 0),
    ),
  );
}

/// Le paysage de l'icône, ou un bateau. Dessiné : aucune photo réelle.
class _Paysage extends StatelessWidget {
  const _Paysage({required this.floue, required this.mer});
  final bool floue;
  final bool mer;

  @override
  Widget build(BuildContext context) {
    final dessin = CustomPaint(painter: _DessinPaysage(mer));
    return DecoratedBox(
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: ClipRect(
        child: floue
            ? ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: 9,
                  sigmaY: 9,
                  tileMode: TileMode.clamp,
                ),
                child: dessin,
              )
            : dessin,
      ),
    );
  }
}

class _DessinPaysage extends CustomPainter {
  const _DessinPaysage(this.mer);
  final bool mer;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300, size.height / 380);
    void rect(double x, double y, double l, double h, int c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, l, h), Paint()..color = Color(c));
    void forme(List<Offset> points, int c) => canvas.drawPath(
      Path()..addPolygon(points, true),
      Paint()..color = Color(c),
    );
    void soleil(double x, double y, double r) => canvas.drawCircle(
      Offset(x, y),
      r,
      Paint()..color = const Color(0xFFF0BD4F),
    );
    canvas.clipRect(const Rect.fromLTWH(0, 0, 300, 380));
    rect(0, 0, 300, 380, 0xFF9CC3DC);
    if (!mer) {
      soleil(216, 92, 32);
      forme(const [
        Offset(-30, 262),
        Offset(102, 150),
        Offset(236, 270),
        Offset(236, 420),
        Offset(-30, 420),
      ], 0xFF7DAB8B);
      forme(const [
        Offset(-30, 330),
        Offset(110, 286),
        Offset(240, 196),
        Offset(330, 262),
        Offset(330, 420),
        Offset(-30, 420),
      ], 0xFF5F9272);
      return;
    }
    rect(0, 205, 300, 175, 0xFF5E93B4);
    canvas.drawPath(
      Path()
        ..moveTo(-10, 330)
        ..quadraticBezierTo(70, 292, 150, 322)
        ..quadraticBezierTo(230, 352, 310, 306)
        ..lineTo(310, 390)
        ..lineTo(-10, 390)
        ..close(),
      Paint()..color = const Color(0xFFEBDDBF),
    );
    soleil(84, 96, 30);
    forme(const [
      Offset(176, 116),
      Offset(176, 214),
      Offset(112, 214),
    ], 0xFFF4F4F2);
    forme(const [
      Offset(186, 142),
      Offset(236, 214),
      Offset(186, 214),
    ], 0xFFF4F4F2);
    forme(const [
      Offset(104, 224),
      Offset(244, 224),
      Offset(226, 250),
      Offset(124, 250),
    ], 0xFF24435C);
  }

  @override
  bool shouldRepaint(_DessinPaysage ancien) => ancien.mer != mer;
}
