import 'package:material_ui/material_ui.dart';

/// La politique de confidentialité, lisible sans Internet. À modifier en même
/// temps que marketing/politique-confidentialite.md.
class EcranConfidentialite extends StatelessWidget {
  const EcranConfidentialite({super.key});

  static const parties = [
    (
      'En bref',
      [
        'Vos photos et vos vidéos restent sur votre téléphone. L’application '
            'ne demande pas l’accès à Internet. Nous ne recevons aucune image '
            'ni aucune information sur vous. Il n’y a ni compte, ni publicité, '
            'ni outil de mesure.',
      ],
    ),
    (
      'Ce que l’application consulte',
      [
        'Avec votre autorisation, elle lit les photos de votre téléphone. Elle '
            'lit aussi vos vidéos, seulement si vous les avez ajoutées. À '
            'partir d’Android 14, vous pouvez n’en partager que certaines.',
        'Si vous avez déjà autorisé l’accès à toutes vos photos, Android donne '
            'accès aux vidéos sans rien afficher. C’est donc le bouton « Ajouter '
            'mes vidéos » de l’application qui recueille votre accord : sans '
            'lui, elle ne lit aucune vidéo.',
        'Elle lit la date, les dimensions, le poids, le dossier et la marque '
            '« favori », ainsi que la durée des vidéos.',
        'Les photos sont analysées sur le téléphone pour rapprocher celles qui '
            'se ressemblent et repérer un code QR ou un code-barres sur une '
            'capture d’écran. L’application retient si la capture montre un '
            'code, jamais ce qu’il contient. Les vidéos ne sont pas analysées.',
        'Elle ne demande pas la position enregistrée dans vos photos.',
      ],
    ),
    (
      'Ce qu’elle garde sur votre téléphone',
      [
        'Vos choix, avec l’identifiant, la date et les dimensions de chaque '
            'photo ou vidéo ; ce qu’elle a retenu de vos habitudes ; les photos '
            'semblables que vous avez triées ensemble ; la liste de ce qu’elle '
            'a mis à la corbeille ; les vidéos qu’elle n’a pas pu lire ; votre réponse sur l’ajout des vidéos.',
        'Des aperçus temporaires, effacés à l’ouverture de l’application et '
            'après une suppression définitive.',
        'Tout cela se trouve dans l’espace privé de l’application, sans être '
            'chiffré séparément, et ne part pas dans la sauvegarde automatique '
            'd’Android.',
      ],
    ),
    (
      'Ce qui est partagé',
      [
        'L’application n’envoie rien, ni à nous ni à d’autres.',
        'Quand vous regardez une vidéo, le lecteur transmet à Android des '
            'mesures techniques, par exemple si la lecture a échoué. Si vous '
            'partagez avec Google les données d’utilisation et de diagnostic '
            'de votre téléphone, Google peut les recueillir. La vidéo '
            'elle-même n’est pas envoyée.',
      ],
    ),
    (
      'Durée et effacement',
      [
        'Quand une photo ou une vidéo a disparu du téléphone depuis 90 jours, '
            'ses choix ne permettent plus de l’identifier. Si l’application '
            'l’a mise à la corbeille, comptez environ cinq mois après ce '
            'moment. Le nettoyage se fait à l’ouverture de l’application. '
            'Restent des totaux '
            'et l’heure approximative des suppressions. Avec un accès limité à '
            'certaines photos, ce délai ne court pas.',
        '« Tout oublier », dans « Vos habitudes », efface ce que l’application '
            'a appris. Restent vos choix, les photos semblables que vous '
            'avez triées ensemble, la liste de la corbeille, les vidéos '
            'impossibles à lire, l’heure '
            'approximative des suppressions et votre réponse sur l’ajout des '
            'vidéos.',
        'Pour tout effacer, désinstallez l’application ou effacez ses données '
            'dans les réglages d’Android. Vos photos et vos vidéos ne sont pas '
            'touchées.',
      ],
    ),
    (
      'Suppression de vos photos et vidéos',
      [
        'Rien ne part sans votre confirmation dans la fenêtre d’Android. Une '
            'photo ou une vidéo va d’abord dans la corbeille du téléphone. Une '
            'suppression définitive demande une action séparée et ne peut pas '
            'être annulée.',
        'Si Google Photos ou un autre service sauvegarde votre galerie, une '
            'suppression sur le téléphone peut aussi retirer la copie de ce '
            'service. L’application ne contrôle pas ce comportement.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text('Confidentialité', style: textes.headlineLarge),
          for (final (titre, paragraphes) in parties) ...[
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
