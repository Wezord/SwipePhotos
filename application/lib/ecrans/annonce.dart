import 'package:material_ui/material_ui.dart';

import '../langues/textes.dart';
import '../publicite.dart';

/// Tout en bas de l'écran de fin, séparée des boutons. Sa place est réservée
/// dès le départ : rien ne bouge sous le doigt quand elle arrive.
class AnnonceDeFin extends StatefulWidget {
  const AnnonceDeFin(this.publicite, {super.key});
  final Publicite publicite;

  @override
  State<AnnonceDeFin> createState() => _AnnonceDeFinState();
}

class _AnnonceDeFinState extends State<AnnonceDeFin> {
  Annonce? _annonce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _charger());
  }

  Future<void> _charger() async {
    final annonce = await widget.publicite.pourEcranDeFin(
      () => mounted && (ModalRoute.of(context)?.isCurrent ?? false),
    );
    if (mounted) {
      setState(() => _annonce = annonce);
    } else {
      annonce?.liberer();
    }
  }

  @override
  void dispose() {
    _annonce?.liberer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Visibility(
      visible: _annonce != null,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Loin des boutons, même quand le message remplit l'écran.
          const SizedBox(height: 24),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              Textes.de(context).publicite,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          _annonce?.vue ?? const SizedBox(height: 50),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}
