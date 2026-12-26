import 'package:material_ui/material_ui.dart';

import '../langues/textes.dart';

/// La politique de confidentialité, lisible sans Internet.
class EcranConfidentialite extends StatelessWidget {
  const EcranConfidentialite({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text(t.confidentialite, style: textes.headlineLarge),
          for (final (titre, paragraphes) in t.politique) ...[
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(titre, style: textes.titleMedium),
            ),
            for (final p in paragraphes)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(p)),
          ],
        ],
      ),
    );
  }
}
