import '../apparence.dart' show majuscule;
import '../apprentissage.dart';
import '../conseils.dart';
import '../galerie.dart';
import '../gouts.dart';
import '../rangement.dart';
import '../semblables.dart';
import '../tri.dart' show Periode;
import 'textes.dart';

class Francais extends Textes {
  const Francais();

  @override
  String get code => 'fr';
  @override
  String get nom => 'Français';

  static const _mois = [
    'janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août',
    'septembre', 'octobre', 'novembre', 'décembre', //
  ];

  // Les deux mots sont féminins : les mêmes phrases servent aux deux.
  String _un(Media m) => m == Media.photo ? 'photo' : 'vidéo';
  String _des(Media m) => '${_un(m)}s';

  @override
  String jour(DateTime d) =>
      '${d.day == 1 ? '1er' : d.day} ${_mois[d.month - 1]} ${d.year}';
  @override
  String poids(int octets) {
    final mo = octets / 1e6;
    if (mo < .1) return '${(octets / 1e3).ceil()}\u00a0Ko';
    final (valeur, unite) = mo >= 1000 ? (mo / 1000, 'Go') : (mo, 'Mo');
    return '${valeur.toStringAsFixed(1).replaceAll('.', ',')}\u00a0$unite';
  }

  @override
  String nombre(Media m, int n) => '$n ${n > 1 ? _des(m) : _un(m)}';
  @override
  String dureeDe(String duree) => 'durée $duree';
  @override
  String get dureeInconnue => 'durée inconnue';

  @override
  String get supprimer => 'Supprimer';
  @override
  String get garder => 'Garder';
  @override
  String get annuler => 'Annuler';
  @override
  String get continuer => 'Continuer';
  @override
  String get reessayer => 'Réessayer';
  @override
  String get annulerDernier => 'Annuler le dernier choix';
  @override
  String vos(Media m) => 'Vos ${_des(m)}';
  @override
  String choisirAutres(Media m) => 'Choisir d’autres ${_des(m)}';

  @override
  String get essayerLeGeste => 'Essayer le geste';
  @override
  String get essaiTitre => 'Essayez le geste';
  @override
  String dessinDExemple(int n, int total) => 'Dessin d’exemple, $n sur $total';
  @override
  String get dessinSeul => 'Dessin d’exemple';
  @override
  String get essaiPasser => 'Passer';
  @override
  (String, String) get essaiFloue =>
      ('Elle est floue.', 'Glissez-la à gauche pour l’écarter.');
  @override
  (String, String) get essaiNette =>
      ('Celle-ci est nette.', 'Glissez-la à droite pour la garder.');
  @override
  (String, String) essaiVers(String dossier) =>
      ('Glissez-la à droite', 'pour la ranger dans « $dossier ».');
  @override
  String get essaiErreurFloue => 'À gauche, pour l’écarter.';
  @override
  String get essaiErreurNette => 'À droite, pour la garder.';
  @override
  String essaiErreurVers(String dossier) => 'À droite, vers « $dossier ».';
  @override
  String get dessinFlou => 'Dessin flou de collines';
  @override
  String get dessinNet => 'Dessin net de collines';
  @override
  String get dessinBateau => 'Dessin d’un bateau en mer';
  @override
  String get boutonsCommeGeste =>
      'Les boutons font la même chose que le geste.';
  @override
  String get resterait => 'À gauche, elle resterait où elle est.';
  @override
  String get essaiRangerTitre => 'Et pour ranger';
  @override
  (String, String) get essaiRangerAide => (
    'Vous pouvez aussi ranger vos photos.',
    'Choisissez d’abord un dossier.',
  );
  @override
  List<String> get dossiersDExemple => const ['Vacances', 'Famille'];
  @override
  String get essaiFini => 'C’est tout';
  @override
  String get rappelListe =>
      'Les photos écartées attendent dans une liste. Vous la relisez avant de '
      'supprimer.';
  @override
  String get rappelAnnuler => 'Une erreur ? Touchez « Annuler », en haut.';
  @override
  String get rappelPasser => 'Vous hésitez ? Touchez « Passer ».';
  @override
  String get rappelRanger =>
      'Pour ranger, ouvrez « Vos photos », puis « Ranger dans un dossier ».';
  @override
  String get rappelRangerVerifier =>
      'Vous vérifiez la liste avant que les photos changent de dossier.';
  @override
  String get rangerMesPhotos => 'Ranger mes photos';
  @override
  (String, String) conseil(Conseil c) => switch (c) {
    Conseil.liste => (
      'Écartée, pas supprimée.',
      'Elle attend dans une liste que vous relirez.',
    ),
    Conseil.semblables => (
      'Elles se ressemblent.',
      'Un mot peut dire laquelle est la plus nette. À vous de choisir.',
    ),
    Conseil.suggestion => (
      'Elle ressemble à ce que vous écartez.',
      'Rien n’est écarté sans vous.',
    ),
    Conseil.ranger => (
      'Des photos à ranger ?',
      'Choisissez d’abord un dossier.',
    ),
  };
  @override
  String get commentTrier => 'Comment trier';
  @override
  String get commentTrierDetail => 'Le geste à essayer, et les options';
  @override
  String get commentTrierAide =>
      'À gauche, vous écartez. À droite, vous gardez. Pour essayer :';
  @override
  String get essaiTrier => 'Trier';
  @override
  String get essaiRanger => 'Ranger';
  @override
  (String, String) get aideAnnuler => (
    'Annuler',
    'En haut du tri. Le dernier choix est défait, puis celui d’avant.',
  );
  @override
  (String, String) get aidePasser =>
      ('Passer', 'Vous hésitez ? La photo reviendra à la fin.');
  @override
  (String, String) get aideMelanger => (
    'Mélanger',
    'Vos photos passent dans le désordre. Celles prises à la suite restent '
        'proches. « Par date » remet l’ordre.',
  );
  @override
  (String, String) get aidePeriode =>
      ('Période', 'Pour ne trier qu’une année ou qu’un mois.');
  @override
  (String, String) get aideSemblables => (
    'Photos semblables',
    'Un mot peut dire laquelle est la plus nette. Il ne tient pas compte des '
        'visages ni des yeux fermés. Vous gardez celles que vous voulez.',
  );
  @override
  (String, String) get aideVideos => (
    'Vidéos',
    'À ajouter quand vous voulez. Les plus lourdes passent d’abord.',
  );
  @override
  (String, String) get aideRanger => (
    'Ranger dans un dossier',
    'Dans « Vos photos ». Vous choisissez un dossier, puis la photo y va à '
        'droite et reste ici à gauche.',
  );
  @override
  (String, String) get aideSupprimer => (
    'Supprimer',
    'Vous relisez la liste, puis vous confirmez. La place se libère quand la '
        'corbeille est vidée.',
  );

  @override
  String get iaTitre => 'L’IA apprend de vos choix';
  @override
  String get iaApprend =>
      'À chaque photo écartée ou gardée, elle retient ce que vous écartez '
      'd’habitude. Il lui faut au moins 8 captures d’écran, '
      'ou 30 autres photos et souvent plus, pour être assez sûre.';
  @override
  String get iaSignale =>
      'Elle vous demande si elle peut vous aider. Si oui, elle signale des '
      'photos par « Celle-ci aussi ? ».';
  @override
  String get iaSeTrompe =>
      'Elle peut se tromper. C’est vous qui choisissez : elle n’écarte et ne '
      'supprime rien toute seule.';
  @override
  String get iaSurLeTelephone =>
      'Elle fonctionne sur votre téléphone, sans Internet. Vos photos ne sont '
      'envoyées nulle part.';
  @override
  String get iaArreter =>
      'Dans « Vos photos », ouvrez « Vos habitudes » pour arrêter ses '
      'suggestions ou tout lui faire oublier.';

  @override
  String get ranger => 'Ranger dans un dossier';
  @override
  String get rangerDetail => 'Déplacer des photos, sans rien supprimer';
  @override
  String get rangerAide =>
      'Vos photos passent une par une. À droite, la photo ira dans le dossier choisi. À gauche, elle reste où elle est.';
  @override
  String get rangerSansPlace =>
      'Ranger ne libère pas de place : les photos changent seulement de dossier.';
  @override
  String get dossierSauvegarde =>
      'Si Google Photos sauvegarde votre téléphone, vérifiez qu’il sauvegarde '
      'aussi ce dossier.';
  @override
  String deplacementEnCours(int faites, int total) =>
      'Déplacement : $faites sur $total';
  @override
  String get nouveauDossier => 'Nouveau dossier';
  @override
  String get nomDuDossier => 'Nom du dossier';
  @override
  String get dossierDansImages =>
      'Il sera créé avec sa première photo, dans « Pictures » sur votre téléphone.';
  @override
  String get creerEtCommencer => 'Créer et commencer';
  @override
  String defautNom(DefautNom d) => switch (d) {
    DefautNom.vide => 'Écrivez un nom.',
    DefautNom.signe => 'Ce nom contient un signe refusé par le téléphone.',
    DefautNom.existe => 'Ce dossier existe déjà.',
  };
  @override
  String get dossierVide => 'Vide';
  @override
  String aDeplacer(int n) => '${nombre(Media.photo, n)} à déplacer';
  @override
  String versDossier(String nom) => 'Vers « $nom »';
  @override
  String get laisserIci => 'Laisser ici';
  @override
  String get deplacer => 'Déplacer';
  @override
  String get rienDeplaceSansAccord =>
      'Rien n’est déplacé tant que vous n’avez pas confirmé.';
  @override
  String get toutVuPourDossier => 'Vous avez tout vu';
  @override
  String rienAProposer(String nom) =>
      'Aucune autre photo à proposer pour « $nom ».';
  @override
  String get autreDossier => 'Choisir un autre dossier';
  @override
  String photosVers(int n, String nom) =>
      '${nombre(Media.photo, n)} vers « $nom »';
  @override
  String get rienADeplacer => 'Rien à déplacer';
  @override
  String get verifierRangementAide =>
      'Une photo n’a rien à y faire ? Touchez « Laisser ici ».';
  @override
  String get resteIci => 'Reste ici';
  @override
  String laisserIciDu(DateTime d) => 'Laisser ici la photo du ${jour(d)}';
  @override
  String deplacerDu(DateTime d) => 'Déplacer finalement la photo du ${jour(d)}';
  @override
  String deplacerNombre(int n) => 'Déplacer ${nombre(Media.photo, n)}';
  @override
  String get confirmationTelephone =>
      'Votre téléphone vous demandera de confirmer.';
  @override
  String get deplacementIncertain =>
      'Des photos ont peut-être changé de dossier. Rouvrez l’application pour '
      'le vérifier.';
  @override
  String get rienDeplace =>
      'Aucune photo n’a été déplacée. Votre liste n’a pas changé.';
  @override
  String photosDans(int n, String nom) =>
      '${nombre(Media.photo, n)} dans « $nom »';
  @override
  String pasDeplacees(int n) => n > 1
      ? '$n photos n’ont pas pu être déplacées. Elles restent à leur place.'
      : 'Une photo n’a pas pu être déplacée. Elle reste à sa place.';
  @override
  String continuerAvec(String nom) => 'Continuer avec « $nom »';
  @override
  String get terminer => 'Terminer';

  @override
  String get accueilTitre => 'On garde ou on jette ?';
  @override
  List<String> get accueilTextes => const [
    'Pour faire de la place sur votre téléphone, vos photos passent une par '
        'une. Glissez à gauche pour écarter, à droite pour garder.',
    'Les photos écartées attendent dans une liste. Vous la relisez avant de '
        'supprimer.',
    'Vos photos restent sur votre téléphone. Elles ne sont envoyées nulle '
        'part.',
  ];
  @override
  String get commencer => 'Montrer mes photos';
  @override
  String refusTitre(Media m) => m == Media.photo
      ? 'Aucune photo à trier pour l’instant'
      : 'Vos vidéos ne sont pas accessibles';
  @override
  List<String> refusTextes(Media m) => m == Media.photo
      ? const [
          'L’application a besoin de voir vos photos pour vous les présenter '
              'une par une. Rien n’est supprimé sans votre accord.',
          'Dans les réglages, touchez « Autorisations », puis « Photos ».',
        ]
      : const [
          'Vous pouvez continuer à trier vos photos, rien ne change pour '
              'elles.',
          'Pour ajouter vos vidéos, ouvrez les réglages, touchez '
              '« Autorisations », puis « Photos et vidéos ».',
        ];
  @override
  String get ouvrirReglages => 'Ouvrir les réglages';
  @override
  String get continuerAvecPhotos => 'Continuer avec les photos';
  @override
  String erreurTitre(Media m) => 'Impossible de lire vos ${_des(m)}';
  @override
  String erreurTexte(Media m) => 'Aucune ${_un(m)} n’a été modifiée.';
  @override
  String get panneMemoire =>
      'Vos derniers choix ne sont pas enregistrés. Le téléphone est peut-être '
      'plein.';
  @override
  String get revenirAuxPhotos => 'Revenir aux photos';

  @override
  String environ(int octets) => 'environ ${poids(octets)}';
  @override
  String encoreAVoir(int n) => 'encore $n à voir';
  @override
  String mediaDu(Media m, DateTime d) =>
      '${m == Media.photo ? 'Photo' : 'Vidéo'} du ${jour(d)}';
  @override
  String get passer => 'Passer';
  @override
  String get melanger => 'Mélanger';
  @override
  String get parDate => 'Par date';
  @override
  String get rienSansConfirmation =>
      'Rien n’est supprimé tant que vous n’avez pas confirmé.';
  @override
  String listeEnCours(Media m, int n, int octets) =>
      '${nombre(m, n)} à supprimer, environ ${poids(octets)}';
  @override
  String get verifier => 'Vérifier';
  @override
  String triFini(Media m) =>
      m == Media.video ? 'Vos vidéos sont triées' : 'Tout est trié';
  @override
  String triFiniTexte(Media m, int aConfirmer) => aConfirmer > 0
      ? 'Il reste à confirmer la suppression de ${nombre(m, aConfirmer)}.'
      : 'Aucune ${_un(m)} n’attend votre avis.';
  @override
  String get verifierEtSupprimer => 'Vérifier et supprimer';

  @override
  String get periode => 'Période';
  @override
  String nomPeriode(Periode p) => switch (p.mois) {
    final m? => '${_mois[m - 1]} ${p.annee}',
    null => '${p.annee}',
  };
  @override
  String get periodeTitre => 'Quelle période trier ?';
  @override
  String get periodeAide =>
      'Seules les photos de cette période passeront. Vos choix déjà faits ne '
      'changent pas.';
  @override
  String get touteLaGalerie => 'Toute la galerie';
  @override
  String touteLAnnee(int annee) => 'Toute l’année $annee';
  @override
  String resteATrier(int n) => '${nombre(Media.photo, n)} à trier';
  @override
  String periodeTriee(String periode) => '$periode : tout est trié';
  @override
  String resteAilleurs(int n) =>
      '${nombre(Media.photo, n)} à trier dans le reste de votre galerie.';
  @override
  String get autrePeriode => 'Choisir une autre période';
  @override
  String get trierToute => 'Trier toute la galerie';
  @override
  String suggestionsPeriode(String periode) => 'Période choisie : $periode.';

  @override
  String questionTitre(TypePhoto type) => type.parComptage
      ? 'Vous signaler les ${this.type(type)} à supprimer ?'
      : 'Vous signaler d’autres photos à supprimer ?';
  @override
  String questionTexte(TypePhoto type, Comptage c) => !type.parComptage
      ? 'Après ${c.total} choix, l’application commence à reconnaître les '
            'photos que vous écartez. Elle peut vous signaler celles qui leur '
            'ressemblent. Elle se trompera parfois : vous déciderez à chaque '
            'fois.'
      : 'Vous avez écarté ${c.supprimees} ${this.type(type)} sur ${c.total}. '
            'L’application peut vous signaler les suivantes. Vous déciderez à chaque '
            'fois.';
  @override
  String get questionOui => 'Oui, me les signaler';
  @override
  String get questionNon => 'Non merci';
  @override
  String get suggestion => 'Celle-ci aussi ?';
  @override
  String suggestionRaison(TypePhoto type, Comptage c) =>
      'Vous avez écarté ${c.supprimees} ${this.type(type)} sur ${c.total}.';
  @override
  String suggestionRessemblance(Ressemblance r) => r.ecartees == r.total
      ? 'Vous avez écarté les ${r.total} photos qui lui ressemblent le plus.'
      : 'Vous avez écarté ${r.ecartees} des ${r.total} photos qui lui '
            'ressemblent le plus.';
  @override
  String get corriger => 'Corriger';

  @override
  String photosSemblables(int n) => '$n photos semblables';
  @override
  String get glisserChacune =>
      'Touchez celles à garder. Glisser à gauche écarte.';
  @override
  String get uneParUne => 'Les voir une par une';
  @override
  String voirEnsemble(int n) => 'Voir les $n ensemble';
  @override
  String photoSur(int numero, int total) => 'photo $numero sur $total';
  @override
  String vignette(int numero, {bool? supprimer}) => switch (supprimer) {
    null => 'Photo $numero',
    true => 'Photo $numero, à supprimer',
    false => 'Photo $numero, gardée',
  };
  @override
  String supprimerLes(int n) => 'Supprimer les $n';
  @override
  String garderLes(int n) => 'Garder les $n';
  @override
  String garderEtSupprimer(int gardees, int supprimees) =>
      'Garder $gardees, supprimer $supprimees';
  @override
  String agrandirNumero(int numero) => 'Agrandir la photo $numero';
  String _remarque(Remarque r) => switch (r) {
    Remarque.plusNette => 'la plus nette',
    Remarque.moinsNette => 'moins nette',
    Remarque.plusPetite => 'plus petite',
    Remarque.sombre => 'trop sombre',
    Remarque.claire => 'trop claire',
  };

  @override
  String avisPhoto(Set<Remarque> remarques, {required bool meilleure}) =>
      majuscule(
        [
          if (meilleure) 'la meilleure',
          for (final r in Remarque.values)
            if (remarques.contains(r)) _remarque(r),
        ].join(', '),
      );

  @override
  String avisPhrase(Avis avis, int place) {
    if (avis.meilleure == place || avis.remarques.every((r) => r.isEmpty)) {
      return avisGroupe(avis);
    }
    final mots = avis.remarques[place];
    return mots.isEmpty ? '' : '${avisPhoto(mots, meilleure: false)}.';
  }

  @override
  String avisGroupe(Avis avis) {
    final n = avis.remarques.length;
    final meilleure = avis.meilleure;
    if (meilleure == null) {
      return avis.remarques.every((r) => r.isEmpty)
          ? 'Les $n se valent.'
          : 'Pas de meilleure évidente.';
    }
    if (avis.remarques[meilleure].contains(Remarque.plusNette)) {
      return 'La meilleure des $n : c’est la plus nette.';
    }
    final defauts = [
      for (final r in Remarque.values)
        if (r != Remarque.plusNette && avis.remarques.any((s) => s.contains(r)))
          n > 2 ? '${_remarque(r)}s' : _remarque(r),
    ].join(' ou ');
    return 'La meilleure des $n : '
        '${n > 2 ? 'les autres sont' : 'l’autre est'} $defauts.';
  }

  @override
  String lireDu(DateTime d) => 'Lire la vidéo du ${jour(d)}';
  @override
  String agrandirDu(DateTime d) => 'Agrandir la photo du ${jour(d)}';
  @override
  String garderDu(Media m, DateTime d) => 'Garder la ${_un(m)} du ${jour(d)}';
  @override
  String supprimerDu(Media m, DateTime d) =>
      'Supprimer finalement la ${_un(m)} du ${jour(d)}';
  @override
  String get apercuImpossible => 'Aperçu impossible';

  @override
  String relectureTitre(Media m, int n) =>
      n > 0 ? '${nombre(m, n)} à supprimer' : 'Rien à supprimer';
  @override
  String relectureAide(Media m) =>
      'Touchez une ${_un(m)} pour '
      '${m == Media.video ? 'la lire' : 'l’agrandir'}, « Garder » pour la '
      'retirer de la liste.';
  @override
  String get voirLaSuite => 'Voir la suite';
  @override
  String get attenteTelephone => 'En attente du téléphone…';
  @override
  String supprimerNombre(Media m, int n, int octets) =>
      'Supprimer ${nombre(m, n)}, environ ${poids(octets)}';
  @override
  String dernieresCopies(int n) => n > 1
      ? 'Attention : $n photos sont peut-être des dernières copies. Leurs '
            'photos semblables sont déjà supprimées.'
      : 'Attention : une photo est peut-être une dernière copie. Ses photos '
            'semblables sont déjà supprimées.';
  @override
  String pasAffichees(Media m, int n) =>
      '${nombre(m, n)} pas encore '
      '${n > 1 ? 'affichées : elles ne seront pas supprimées' : 'affichée : elle ne sera pas supprimée'}. '
      'Remontez pour ${n > 1 ? 'les' : 'la'} voir.';
  @override
  String versLaCorbeille(int n) => n > 1
      ? 'Elles iront dans la corbeille du téléphone. Vous pourrez encore les '
            'récupérer.'
      : 'Elle ira dans la corbeille du téléphone. Vous pourrez encore la '
            'récupérer.';
  @override
  String get regardezTout => 'Regardez toute la liste avant de supprimer.';
  @override
  String sauvegardeTitre(Media m) => 'Vos ${_des(m)} sont-elles sauvegardées ?';
  @override
  String sauvegardeTexte(Media m) =>
      'Si Google Photos ou un autre service sauvegarde votre galerie, une '
      '${_un(m)} supprimée ici peut rester dans votre compte et s’y afficher '
      'encore, ou en disparaître aussi. L’application ne peut pas le vérifier. '
      'En cas de doute, commencez par une seule ${_un(m)}.';
  @override
  String get sauvegardeCompris => 'J’ai compris, continuer';
  @override
  String get echecMemoire =>
      'Rien n’a été supprimé : l’application n’arrive pas à enregistrer. '
      'Libérez un peu de place, puis réessayez.';
  @override
  String get echecSuppression =>
      'La suppression n’a pas marché. Votre liste est intacte.';
  @override
  String get rienSupprimeListe =>
      'Rien n’a été supprimé. Votre liste est intacte.';
  @override
  String introuvables(Media m) =>
      'Ces ${_des(m)} sont introuvables ou ont changé. Rien n’a été supprimé.';

  @override
  String bilanTitre(int octets) => 'Environ ${poids(octets)} dans la corbeille';
  @override
  String get bilanRien => 'Rien n’a été supprimé';
  @override
  String get bilanAVerifier => 'Suppression à vérifier';
  @override
  String bilanCorbeille(Media m, int n) =>
      '${nombre(m, n)} que vous pouvez encore récupérer. La place n’est pas '
      'encore libérée : elle le sera quand la corbeille du téléphone sera '
      'vidée.';
  @override
  String copieEnLigne(Media m) =>
      'Vous voyez encore une ${_un(m)} dans Google Photos ? C’est sans doute '
      'sa copie en ligne : l’application ne peut pas la retirer. La supprimer '
      'dans Google Photos l’enlève aussi de votre compte et de vos autres '
      'appareils.';
  @override
  String bilanIncertaines(Media m, int n) =>
      '${nombre(m, n)} : le téléphone a accepté, mais l’application n’a pas pu '
      'vérifier. Regardez dans votre galerie.';
  @override
  String bilanRestees(Media m, int n) =>
      '${nombre(m, n)} : pas de suppression. Elles restent dans votre liste.';
  @override
  String bilanDernieres(Media m, int n) =>
      '${nombre(m, n)} : gardée${n > 1 ? 's' : ''}, car celle que vous vouliez '
      'garder à la place n’est plus dans votre galerie.';
  @override
  String bilanIntrouvables(Media m, int n) =>
      '${nombre(m, n)} : introuvables ou modifiées, donc laissées de côté.';
  @override
  String voirCorbeille(Media m) =>
      'Voir la corbeille ou reprendre une ${_un(m)}';

  @override
  String corbeilleTitre(Media m, int n) =>
      n > 0 ? '${nombre(m, n)} dans la corbeille' : 'Rien dans la corbeille';
  @override
  String corbeilleAide(int n, String effacement) =>
      '$effacement Pour ${n > 1 ? 'en sauver une' : 'la sauver'}, touchez '
      '« Reprendre » : elle revient dans votre galerie.';
  @override
  String corbeilleVide(Media m) =>
      'Cet écran montre les ${_des(m)} supprimées avec cette application et '
      'encore récupérables.';
  @override
  String effacement(int n, {DateTime? premiere, DateTime? derniere}) {
    final debut = n > 1 ? 'Android les efface seul' : 'Android l’efface seul';
    if (premiere == null || derniere == null) {
      return '$debut, en général au bout de 30 jours.';
    }
    return jour(premiere) == jour(derniere)
        ? '$debut, vers le ${jour(premiere)}.'
        : '$debut, entre le ${jour(premiere)} et le ${jour(derniere)} environ.';
  }

  @override
  String get toutReprendre => 'Tout reprendre';
  @override
  String get reprendre => 'Reprendre';
  @override
  String reprendreDu(Media m, DateTime d) =>
      'Reprendre la ${_un(m)} du ${jour(d)}';
  @override
  String deRetour(Media m, int n) =>
      '${nombre(m, n)} de retour dans votre galerie.';
  @override
  String get rienChange => 'Rien n’a changé.';
  @override
  String rendreLaPlace(Media m, int n, int octets) =>
      'Pour rendre la place tout de suite, environ ${poids(octets)}. Vous ne '
      'pourrez plus récupérer '
      '${n > 1 ? 'ces ${_des(m)}' : 'cette ${_un(m)}'}.';
  @override
  String supprimerDefinitivement(Media m, int n) =>
      'Supprimer définitivement ${nombre(m, n)}';
  @override
  String get laisserDansCorbeille => 'Laisser dans la corbeille';
  @override
  String misesDeCote(Media m, int n) =>
      n > 1 ? '$n ${_des(m)} mises de côté' : 'Une ${_un(m)} mise de côté';
  @override
  String misesDeCoteTexte(Media m, int n) =>
      'Vous aviez gardé une ${_un(m)} semblable, mais elle n’est plus dans '
      'votre galerie. '
      '${n > 1 ? 'Ce sont peut-être les dernières copies' : 'C’est peut-être la dernière copie'}. '
      'Une suppression définitive ne peut pas être annulée.';
  @override
  String get supprimerQuandMeme => 'Supprimer quand même';
  @override
  String laLaisser(int n) => n > 1 ? 'Les laisser' : 'La laisser';
  @override
  String libereCetteFois(int octets) =>
      'Environ ${poids(octets)} libérés cette fois.';
  @override
  String get rienDefinitif => 'Rien n’a été supprimé définitivement.';
  @override
  String libereEnTout(int octets, {required bool ensemble}) =>
      'Environ ${poids(octets)} libérés en tout'
      '${ensemble ? ', photos et vidéos ensemble' : ''}';

  @override
  String get aVerifier => 'À vérifier';
  @override
  String listeVide(Media m) => 'Aucune ${_un(m)} dans votre liste';
  @override
  String listeAVerifier(Media m, int n, int octets) =>
      '${nombre(m, n)}, environ ${poids(octets)}, encore sur votre téléphone';
  @override
  String get dansLaCorbeille => 'Dans la corbeille';
  @override
  String corbeilleSansRien(Media m) => 'Aucune ${_un(m)}';
  @override
  String corbeilleContenu(Media m, int n, int octets) =>
      '${nombre(m, n)}, environ ${poids(octets)}. Pour reprendre une ${_un(m)} '
      'ou rendre la place';
  @override
  String get placeLiberee => 'Place libérée';
  @override
  String get aucuneVideoATrier => 'Aucune vidéo à trier';
  @override
  String get videosTriees => 'Toutes vos vidéos sont triées';
  @override
  String get continuerTri => 'Continuer le tri';
  @override
  String get aucuneVideoEnAttente => 'Aucune vidéo n’attend votre avis';
  @override
  String videosAVoir(int n) =>
      '${nombre(Media.video, n)} à voir, les plus lourdes d’abord';
  @override
  String get videosChoisies =>
      'L’application voit seulement les vidéos choisies';
  @override
  String get videosGardees => 'Vidéos gardées';
  @override
  String get videosPlusLourdes => 'Souvent plus lourdes que les photos';
  @override
  String get chargement => 'Chargement…';
  @override
  String get pasAccessibles => 'Pas accessibles';
  @override
  String videosRestantes(int n) =>
      n > 0 ? '${nombre(Media.video, n)} à voir' : 'Aucune à voir';

  @override
  String get suggestions => 'Celles-ci aussi ?';
  @override
  String get suggestionsDetail => 'Ce que l’application vous propose d’écarter';
  @override
  String get suggestionsAide =>
      'Elles ressemblent à ce que vous écartez. Rien n’est choisi d’avance.';
  @override
  String get ecarter => 'Écarter';
  @override
  String get ecartee => 'Écartée';
  @override
  String rechercheEnCours(int vues, int total) =>
      'Recherche en cours : $vues photos regardées sur $total. Gardez cet écran '
      'ouvert.';
  @override
  String suggestionsNombre(int n, {required bool encore}) => n == 0
      ? encore
            ? 'Aucune suggestion pour l’instant.'
            : 'Aucune suggestion. Elles viendront avec vos prochains choix.'
      : n == 1
      ? '1 suggestion'
      : '$n suggestions';
  @override
  String mettreDansLaListeDu(DateTime d) =>
      'Mettre dans la liste la photo du ${jour(d)}';
  @override
  String sortirDeLaListeDu(DateTime d) =>
      'Retirer de la liste la photo du ${jour(d)}';

  @override
  String get habitudes => 'Vos habitudes';
  @override
  String get habitudesDetail => 'Ce que l’application a retenu de vos choix';
  @override
  String get habitudesAide =>
      'L’application apprend de vos choix, sur ce téléphone seulement.';
  @override
  String get ceQuiCompte => 'Ce qui compte, ce qui ne compte pas';
  @override
  String get ceQuiCompteTexte =>
      'Écarter une photo, c’est la mettre dans la liste à supprimer. Les '
      'captures d’écran sont comptées. Les autres photos sont comparées à '
      'celles que vous avez écartées ou gardées. Les choix faits dans un '
      'groupe de photos semblables ou dans « Celles-ci aussi ? » ne comptent '
      'pas.';
  @override
  String type(TypePhoto type) => switch (type) {
    TypePhoto.capture => 'captures d’écran',
    TypePhoto.autre => 'autres photos',
  };
  @override
  String get signaler => 'Me les signaler';
  @override
  String get nePlusSignaler => 'Ne plus me les signaler';
  @override
  String ecartees(int n) => n > 1 ? 'écartées' : 'écartée';
  @override
  String gardees(int n) => n > 1 ? 'gardées' : 'gardée';
  @override
  String encoreDesChoix(int n) =>
      'Encore $n choix avant de pouvoir vous les signaler.';
  @override
  String get choixVarient => 'Vos choix varient, donc pas de suggestion.';
  @override
  String get pasEncoreSur =>
      'L’application compare ses prévisions à vos choix. Elle n’est pas encore '
      'assez sûre pour vous signaler des photos.';
  @override
  String get imagesIllisibles =>
      'L’analyse des images ne fonctionne pas sur ce téléphone.';
  @override
  String get suggestionsPossibles => 'Suggestions possibles, si vous voulez.';
  @override
  String suggestionsActives(TypePhoto type) => !type.parComptage
      ? 'Suggestions actives, sauf pour les favoris, les photos où '
            'l’application voit un visage et celles avec un code QR ou un '
            'code-barres. Un visage petit ou de profil peut lui échapper.'
      : 'Suggestions actives, sauf pour les favoris, les captures de moins de 30 '
            'jours et celles avec un code QR ou un code-barres, comme un billet.';
  @override
  String suggestionsEnPause(TypePhoto type) => !type.parComptage
      ? 'L’application n’est plus assez sûre d’elle : suggestions en pause.'
      : 'Vous en gardez de plus en plus : suggestions en pause.';
  @override
  String get suggestionsCoupees => 'Vous avez coupé ces suggestions.';
  @override
  String get oublierChoix => 'Oublier ces choix';
  @override
  String get toutOublier => 'Tout oublier';
  @override
  String get toutOublierTitre => 'Tout oublier ?';
  @override
  String get toutOublierTexte =>
      'L’application efface ce qu’elle a appris et repart de zéro. Aucune '
      'photo n’est supprimée. Votre liste à vérifier et la corbeille ne '
      'changent pas.';

  @override
  String get videosQuestion => 'Et vos vidéos ?';
  @override
  String get videosPoids => 'Une vidéo pèse en général bien plus qu’une photo.';
  @override
  String get ajouterVideos => 'Ajouter mes vidéos';
  @override
  String get videosTitre => 'Trier aussi vos vidéos ?';
  @override
  List<String> get videosTextes => const [
    'Une vidéo pèse en général bien plus qu’une photo. L’application vous les '
        'montre une par une, les plus lourdes d’abord.',
    'Elles restent sur votre téléphone. Elles ont leur propre liste, et rien '
        'n’est supprimé sans votre accord.',
    'Si vous avez déjà accepté toutes les photos, votre téléphone ne demandera '
        'rien : l’application verra vos vidéos dès que vous touchez « Ajouter '
        'mes vidéos ».',
    'Vous pourrez aussi les ajouter plus tard depuis « Vos photos ».',
  ];
  @override
  String get pasMaintenant => 'Pas maintenant';
  @override
  String get lire => 'Lire';
  @override
  String get pause => 'Pause';
  @override
  String get couperSon => 'Couper le son';
  @override
  String get activerSon => 'Activer le son';
  @override
  String get lectureImpossible =>
      'Lecture impossible ici : vous n’avez pas pu voir cette vidéo. Elle est '
      'peut-être abîmée, ou stockée en ligne. Regardez-la dans votre galerie '
      'avant de la supprimer.';
  @override
  String videosPasVues(Media m, int n) =>
      '${nombre(m, n)} : lecture impossible ici, vous ne '
      '${n > 1 ? 'les avez pas vues' : 'l’avez pas vue'}. Regardez dans votre '
      'galerie avant de supprimer.';

  @override
  String get langue => 'Langue';
  @override
  String get langueDuTelephone => 'Langue du téléphone';
  @override
  String get confidentialite => 'Confidentialité';
  @override
  String get confidentialiteDetail => 'Ce que l’application lit et garde';
  @override
  String get licences => 'Licences';
  @override
  String get licencesDetail => 'Ce que l’application doit à d’autres';
  @override
  String get licencesAide =>
      'L’application contient des modèles, une police et des bibliothèques faits par d’autres. Voici leurs licences, en anglais.';
  @override
  String get licencesModeles => 'Modèles d’image';
  @override
  String get licencesAutres => 'Autres bibliothèques';
  @override
  String get licencesAutresDetail =>
      'Flutter et les bibliothèques de l’application';
  @override
  List<Partie> get politique => const [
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
            'se ressemblent et comparer leur netteté et leur luminosité, '
            'reconnaître celles qui ressemblent aux photos que '
            'vous écartez, et repérer un code QR ou un code-barres. '
            'L’application retient si une photo montre un code, jamais ce qu’il '
            'contient. Les vidéos ne sont pas analysées.',
        'Sauf pour les captures d’écran, elle regarde aussi s’il y a un visage, '
            'pour ne pas vous proposer de supprimer cette photo. Un visage '
            'petit ou de profil peut lui échapper. Elle ne reconnaît pas les personnes et ne '
            'compare pas les visages.',
        'Elle ne demande pas la position enregistrée dans vos photos.',
      ],
    ),
    (
      'Ce qu’elle garde sur votre téléphone',
      [
        'Vos choix, avec l’identifiant, la date et les dimensions de chaque '
            'photo ou vidéo ; ce qu’elle a retenu de vos habitudes ; pour les '
            'photos analysées, un résumé de 64 nombres, trop court pour revoir '
            'l’image, et la présence ou non d’un visage ; les photos '
            'semblables que vous avez triées ensemble ; la liste de ce qu’elle '
            'a mis à la corbeille ; si l’analyse des images marche sur ce téléphone ; les vidéos qu’elle n’a pas pu lire ; votre réponse sur l’ajout des vidéos ; la langue choisie ; les conseils déjà montrés ; pour chaque dossier où vous rangez, son nom et les photos à y déplacer ou à laisser à leur place.',
        'Des aperçus temporaires, effacés à l’ouverture de l’application et '
            'après une suppression définitive.',
        'Tout cela se trouve dans l’espace privé de l’application, sans être '
            'chiffré séparément, et ne part pas dans la sauvegarde automatique '
            'd’Android.',
      ],
    ),
    (
      'Ce qui est partagé',
      ['L’application n’envoie rien, ni à nous ni à d’autres.'],
    ),
    (
      'Durée et effacement',
      [
        'Quand une photo ou une vidéo a disparu du téléphone depuis 90 jours, '
            'ses choix ne sont plus liés à elle : ni son identifiant, ni sa '
            'date, ni ses dimensions. Le résumé de son image peut rester dans '
            'ce que l’application a appris, avec les 1 000 derniers choix au '
            'plus. Si l’application '
            'l’a mise à la corbeille, comptez environ cinq mois après ce '
            'moment. Le nettoyage se fait à l’ouverture de l’application. '
            'Restent des totaux '
            'et l’heure approximative des suppressions. Avec un accès limité à '
            'certaines photos, ce délai ne court pas.',
        '« Tout oublier », dans « Vos habitudes », efface ce que l’application '
            'a appris. Restent vos choix, y compris de rangement, les photos semblables que vous '
            'avez triées ensemble, la liste de la corbeille, les vidéos '
            'impossibles à lire, si l’analyse des images marche sur ce '
            'téléphone, l’heure '
            'approximative des suppressions, votre réponse sur l’ajout des '
            'vidéos, la langue choisie et les conseils déjà montrés.',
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
        'Si vous rangez des photos, elles changent de dossier seulement après '
            'votre confirmation dans la fenêtre d’Android.',
        'Si Google Photos ou un autre service sauvegarde votre galerie, une '
            'suppression sur le téléphone peut laisser la copie de ce service '
            'ou la retirer aussi. L’application ne contrôle pas ce '
            'comportement.',
      ],
    ),
  ];
}
