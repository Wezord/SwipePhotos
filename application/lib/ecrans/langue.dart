import 'package:material_ui/material_ui.dart';

import '../langue.dart';
import '../langues/textes.dart';

/// Chaque langue est écrite dans sa propre langue, pour s'y retrouver.
class EcranLangue extends StatelessWidget {
  const EcranLangue({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Textes.de(context);
    final langue = AccesLangue.de(context);
    return Scaffold(
      appBar: AppBar(),
      body: RadioGroup<String?>(
        groupValue: langue.code,
        onChanged: langue.choisir,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                t.langue,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            RadioListTile<String?>(
              value: null,
              title: Text(t.langueDuTelephone),
            ),
            for (final l in langues)
              RadioListTile<String?>(value: l.code, title: Text(l.nom)),
          ],
        ),
      ),
    );
  }
}
