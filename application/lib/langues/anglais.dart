import '../apparence.dart' show majuscule;
import '../apprentissage.dart';
import '../conseils.dart';
import '../galerie.dart';
import '../gouts.dart';
import '../rangement.dart';
import '../semblables.dart';
import '../tri.dart' show Periode;
import 'textes.dart';

class Anglais extends Textes {
  const Anglais();

  @override
  String get code => 'en';
  @override
  String get nom => 'English';

  static const _mois = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December', //
  ];

  String _un(Media m) => m == Media.photo ? 'photo' : 'video';
  String _des(Media m) => '${_un(m)}s';
  String _les(int n) => n == 1 ? 'it' : 'them';

  @override
  String jour(DateTime d) => '${_mois[d.month - 1]} ${d.day}, ${d.year}';
  @override
  String poids(int octets) {
    final mo = octets / 1e6;
    if (mo < .1) return '${(octets / 1e3).ceil()}\u00a0KB';
    final (valeur, unite) = mo >= 1000 ? (mo / 1000, 'GB') : (mo, 'MB');
    return '${valeur.toStringAsFixed(1)}\u00a0$unite';
  }

  @override
  String nombre(Media m, int n) => '$n ${n == 1 ? _un(m) : _des(m)}';
  @override
  String dureeDe(String duree) => 'length $duree';
  @override
  String get dureeInconnue => 'unknown length';

  @override
  String get supprimer => 'Delete';
  @override
  String get garder => 'Keep';
  @override
  String get annuler => 'Cancel';
  @override
  String get continuer => 'Continue';
  @override
  String get reessayer => 'Try again';
  @override
  String get annulerDernier => 'Undo last choice';
  @override
  String vos(Media m) => 'Your ${_des(m)}';
  @override
  String choisirAutres(Media m) => 'Choose other ${_des(m)}';

  @override
  String get essayerLeGeste => 'Try the swipe';
  @override
  String get essaiTitre => 'Try the swipe';
  @override
  String dessinDExemple(int n, int total) => 'Sample drawing, $n of $total';
  @override
  String get dessinSeul => 'Sample drawing';
  @override
  String get essaiPasser => 'Skip';
  @override
  (String, String) get essaiFloue =>
      ('This one is blurry.', 'Swipe left to mark it for deletion.');
  @override
  (String, String) get essaiNette =>
      ('This one is sharp.', 'Swipe right to keep it.');
  @override
  (String, String) essaiVers(String dossier) =>
      ('Swipe right', 'to put it in “$dossier”.');
  @override
  String get essaiErreurFloue => 'To the left, to mark it for deletion.';
  @override
  String get essaiErreurNette => 'To the right, to keep it.';
  @override
  String essaiErreurVers(String dossier) => 'To the right, for “$dossier”.';
  @override
  String get dessinFlou => 'Blurry drawing of hills';
  @override
  String get dessinNet => 'Sharp drawing of hills';
  @override
  String get dessinBateau => 'Drawing of a boat at sea';
  @override
  String get boutonsCommeGeste => 'The buttons do the same as the swipe.';
  @override
  String get resterait => 'To the left, it would stay where it is.';
  @override
  String get essaiRangerTitre => 'And to organize';
  @override
  (String, String) get essaiRangerAide =>
      ('You can also sort photos into folders.', 'Choose a folder first.');
  @override
  List<String> get dossiersDExemple => const ['Vacation', 'Family'];
  @override
  String get essaiFini => 'That’s all';
  @override
  String get rappelListe =>
      'Photos to delete wait in a list. You go through it before deleting.';
  @override
  String get rappelAnnuler => 'Made a mistake? Tap the undo arrow at the top.';
  @override
  String get rappelPasser => 'Not sure? Tap “Skip”.';
  @override
  String get rappelRanger =>
      'To organize, open “Your photos”, then “Move to a folder”.';
  @override
  String get rappelRangerVerifier =>
      'You review the list before the photos change folders.';
  @override
  String get rangerMesPhotos => 'Move my photos';
  @override
  (String, String) conseil(Conseil c) => switch (c) {
    Conseil.liste => (
      'Set aside, not deleted.',
      'It waits in a list you will go through.',
    ),
    Conseil.semblables => (
      'These look alike.',
      'A note may say which is sharpest. You choose.',
    ),
    Conseil.suggestion => (
      'It looks like what you mark for deletion.',
      'Nothing is marked without you.',
    ),
    Conseil.ranger => ('Photos to organize?', 'Choose a folder first.'),
  };
  @override
  String get commentTrier => 'How to sort';
  @override
  String get commentTrierDetail => 'Try the swipe, and see the options';
  @override
  String get commentTrierAide =>
      'Swipe left to mark for deletion, right to keep. To try it:';
  @override
  String get essaiTrier => 'Sort';
  @override
  String get essaiRanger => 'Organize';
  @override
  (String, String) get aideAnnuler => (
    'Undo',
    'At the top while sorting. It undoes the last choice, then the one before.',
  );
  @override
  (String, String) get aidePasser =>
      ('Skip', 'Not sure? The photo will come back at the end.');
  @override
  (String, String) get aideMelanger => (
    'Shuffle',
    'Your photos come up in random order. Those taken one after another stay '
        'close together. “By date” restores the order.',
  );
  @override
  (String, String) get aidePeriode =>
      ('Dates', 'To sort a single year or month.');
  @override
  (String, String) get aideSemblables => (
    'Similar photos',
    'A note may say which is sharpest. It does not take faces or closed eyes '
        'into account. You keep the ones you want.',
  );
  @override
  (String, String) get aideVideos =>
      ('Videos', 'Add them whenever you like. The largest come first.');
  @override
  (String, String) get aideRanger => (
    'Move to a folder',
    'In “Your photos”. You choose a folder, then swipe right to move the photo '
        'there, left to leave it here.',
  );
  @override
  (String, String) get aideSupprimer => (
    'Delete',
    'You go through the list, then confirm. Space is freed when the trash is '
        'emptied.',
  );

  @override
  String get iaTitre => 'The AI learns from your choices';
  @override
  String get iaApprend =>
      'Each time you keep a photo or mark it for deletion, it learns what you '
      'usually delete. It needs at least 8 screenshots, or 30 other '
      'photos and often more, to be sure enough.';
  @override
  String get iaSignale =>
      'It asks if it can help. If you say yes, it points out photos with '
      '“This one too?”.';
  @override
  String get iaSeTrompe =>
      'It can be wrong. You decide: it never marks or deletes anything on its '
      'own.';
  @override
  String get iaSurLeTelephone =>
      'It runs on your phone, without the internet. Your photos are not sent '
      'anywhere.';
  @override
  String get iaArreter =>
      'In “Your photos”, open “Your habits” to stop its suggestions or make it '
      'forget everything.';

  @override
  String get ranger => 'Move to a folder';
  @override
  String get rangerDetail => 'Move photos without deleting anything';
  @override
  String get rangerAide =>
      'Your photos come up one at a time. Swipe right to put the photo in the folder you chose, left to leave it where it is.';
  @override
  String get rangerSansPlace =>
      'This does not free up space: the photos only change folders.';
  @override
  String get dossierSauvegarde =>
      'If Google Photos backs up your phone, check that it backs up this '
      'folder too.';
  @override
  String deplacementEnCours(int faites, int total) =>
      'Moving: $faites of $total';
  @override
  String get nouveauDossier => 'New folder';
  @override
  String get nomDuDossier => 'Folder name';
  @override
  String get dossierDansImages =>
      'It will be created with its first photo, in “Pictures” on your phone.';
  @override
  String get creerEtCommencer => 'Create and start';
  @override
  String defautNom(DefautNom d) => switch (d) {
    DefautNom.vide => 'Enter a name.',
    DefautNom.signe =>
      'This name contains a character your phone does not allow.',
    DefautNom.existe => 'This folder already exists.',
  };
  @override
  String get dossierVide => 'Empty';
  @override
  String aDeplacer(int n) => '${nombre(Media.photo, n)} to move';
  @override
  String versDossier(String nom) => 'To “$nom”';
  @override
  String get laisserIci => 'Leave here';
  @override
  String get deplacer => 'Move';
  @override
  String get rienDeplaceSansAccord => 'Nothing moves until you confirm.';
  @override
  String get toutVuPourDossier => 'You have seen them all';
  @override
  String rienAProposer(String nom) => 'No other photos to suggest for “$nom”.';
  @override
  String get autreDossier => 'Choose another folder';
  @override
  String photosVers(int n, String nom) => '${nombre(Media.photo, n)} to “$nom”';
  @override
  String get rienADeplacer => 'Nothing to move';
  @override
  String get verifierRangementAide =>
      'Does a photo not belong there? Tap “Leave here”.';
  @override
  String get resteIci => 'Stays here';
  @override
  String laisserIciDu(DateTime d) => 'Leave the photo from ${jour(d)} here';
  @override
  String deplacerDu(DateTime d) => 'Move the photo from ${jour(d)} after all';
  @override
  String deplacerNombre(int n) => 'Move ${nombre(Media.photo, n)}';
  @override
  String get confirmationTelephone => 'Your phone will ask you to confirm.';
  @override
  String get deplacementIncertain =>
      'Some photos may have changed folders. Reopen the app to check.';
  @override
  String get rienDeplace => 'No photos were moved. Your list has not changed.';
  @override
  String photosDans(int n, String nom) => '${nombre(Media.photo, n)} in “$nom”';
  @override
  String pasDeplacees(int n) => n > 1
      ? '$n photos could not be moved. They stay where they are.'
      : 'One photo could not be moved. It stays where it is.';
  @override
  String continuerAvec(String nom) => 'Continue with “$nom”';
  @override
  String get terminer => 'Done';

  @override
  String get accueilTitre => 'Keep it or toss it?';
  @override
  List<String> get accueilTextes => const [
    'To make room on your phone, your photos come up one at a time. Swipe '
        'left to set one aside for deletion, right to keep it.',
    'Photos to delete wait in a list. You go through it before deleting.',
    'Your photos stay on your phone. They are not sent anywhere.',
  ];
  @override
  String get commencer => 'Show my photos';
  @override
  String refusTitre(Media m) => m == Media.photo
      ? 'No photos to sort yet'
      : 'Your videos are not accessible';
  @override
  List<String> refusTextes(Media m) => m == Media.photo
      ? const [
          'The app needs to see your photos to show them to you one by one. '
              'Nothing is deleted without your consent.',
          'In settings, tap “Permissions”, then “Photos”.',
        ]
      : const [
          'You can keep sorting your photos. Nothing changes for them.',
          'To add your videos, open settings, tap “Permissions”, then “Photos '
              'and videos”.',
        ];
  @override
  String get ouvrirReglages => 'Open settings';
  @override
  String get continuerAvecPhotos => 'Continue with photos';
  @override
  String erreurTitre(Media m) => 'Your ${_des(m)} can’t be read';
  @override
  String erreurTexte(Media m) => 'No ${_un(m)} was changed.';
  @override
  String get panneMemoire =>
      'Your latest choices are not saved. Your phone may be full.';
  @override
  String get revenirAuxPhotos => 'Back to photos';

  @override
  String environ(int octets) => 'about ${poids(octets)}';
  @override
  String encoreAVoir(int n) => '$n left to review';
  @override
  String mediaDu(Media m, DateTime d) =>
      '${m == Media.photo ? 'Photo' : 'Video'} from ${jour(d)}';
  @override
  String get passer => 'Skip';
  @override
  String get melanger => 'Shuffle';
  @override
  String get parDate => 'By date';
  @override
  String get rienSansConfirmation => 'Nothing is deleted until you confirm.';
  @override
  String listeEnCours(Media m, int n, int octets) =>
      '${nombre(m, n)} to delete, about ${poids(octets)}';
  @override
  String get verifier => 'Review';
  @override
  String triFini(Media m) =>
      m == Media.video ? 'Your videos are sorted' : 'All sorted';
  @override
  String triFiniTexte(Media m, int aConfirmer) => aConfirmer > 0
      ? 'You still have to confirm the deletion of ${nombre(m, aConfirmer)}.'
      : 'No ${_un(m)} is waiting for your decision.';
  @override
  String get verifierEtSupprimer => 'Review and delete';

  @override
  String get periode => 'Dates';
  @override
  String nomPeriode(Periode p) => switch (p.mois) {
    final m? => '${_mois[m - 1]} ${p.annee}',
    null => '${p.annee}',
  };
  @override
  String get periodeTitre => 'Which dates do you want to sort?';
  @override
  String get periodeAide =>
      'Only photos from these dates will come up. The choices you already made '
      'do not change.';
  @override
  String get touteLaGalerie => 'Whole gallery';
  @override
  String touteLAnnee(int annee) => 'All of $annee';
  @override
  String resteATrier(int n) => '${nombre(Media.photo, n)} to sort';
  @override
  String periodeTriee(String periode) => '$periode: all sorted';
  @override
  String resteAilleurs(int n) =>
      '${nombre(Media.photo, n)} left to sort in the rest of your gallery.';
  @override
  String get autrePeriode => 'Choose other dates';
  @override
  String get trierToute => 'Sort the whole gallery';
  @override
  String suggestionsPeriode(String periode) => 'Dates chosen: $periode.';

  @override
  String questionTitre(TypePhoto type) => type.parComptage
      ? 'Point out ${this.type(type)} to delete?'
      : 'Point out other photos to delete?';
  @override
  String questionTexte(TypePhoto type, Comptage c) => !type.parComptage
      ? 'After ${c.total} choices, the app is starting to recognize the photos '
            'you mark for deletion. It can point out the ones that look like '
            'them. It will sometimes be wrong: you will decide every time.'
      : '${suggestionRaison(type, c)} The app can point out the next ones. You '
            'will decide every time.';
  @override
  String get questionOui => 'Yes, point them out';
  @override
  String get questionNon => 'No thanks';
  @override
  String get suggestion => 'This one too?';
  @override
  String suggestionRaison(TypePhoto type, Comptage c) =>
      'You marked ${c.supprimees} of ${c.total} ${this.type(type)} for '
      'deletion.';
  @override
  String suggestionRessemblance(Ressemblance r) => r.ecartees == r.total
      ? 'You marked the ${r.total} photos most like it for deletion.'
      : 'You marked ${r.ecartees} of the ${r.total} photos most like it for '
            'deletion.';
  @override
  String get corriger => 'Change';

  @override
  String photosSemblables(int n) => '$n similar photos';
  @override
  String get glisserChacune =>
      'Tap the ones to keep. Swiping left marks for deletion.';
  @override
  String get uneParUne => 'See them one by one';
  @override
  String voirEnsemble(int n) => 'See all $n together';
  @override
  String photoSur(int numero, int total) => 'photo $numero of $total';
  @override
  String vignette(int numero, {bool? supprimer}) => switch (supprimer) {
    null => 'Photo $numero',
    true => 'Photo $numero, to delete',
    false => 'Photo $numero, kept',
  };
  @override
  String supprimerLes(int n) => 'Delete all $n';
  @override
  String garderLes(int n) => 'Keep all $n';
  @override
  String garderEtSupprimer(int gardees, int supprimees) =>
      'Keep $gardees, delete $supprimees';
  @override
  String agrandirNumero(int numero) => 'Enlarge photo $numero';
  String _remarque(Remarque r) => switch (r) {
    Remarque.plusNette => 'the sharpest',
    Remarque.moinsNette => 'less sharp',
    Remarque.plusPetite => 'smaller',
    Remarque.sombre => 'too dark',
    Remarque.claire => 'too bright',
  };

  @override
  String avisPhoto(Set<Remarque> remarques, {required bool meilleure}) =>
      majuscule(
        [
          if (meilleure) 'the best',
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
          ? n == 2
                ? 'Both are about equal.'
                : 'All $n are about equal.'
          : 'No clear best one.';
    }
    if (avis.remarques[meilleure].contains(Remarque.plusNette)) {
      return 'The best of $n: it’s the sharpest.';
    }
    final defauts = [
      for (final r in Remarque.values)
        if (r != Remarque.plusNette && avis.remarques.any((s) => s.contains(r)))
          _remarque(r),
    ].join(' or ');
    return 'The best of $n: '
        '${n > 2 ? 'the others are' : 'the other is'} $defauts.';
  }

  @override
  String lireDu(DateTime d) => 'Play the video from ${jour(d)}';
  @override
  String agrandirDu(DateTime d) => 'Enlarge the photo from ${jour(d)}';
  @override
  String garderDu(Media m, DateTime d) => 'Keep the ${_un(m)} from ${jour(d)}';
  @override
  String supprimerDu(Media m, DateTime d) =>
      'Delete the ${_un(m)} from ${jour(d)} after all';
  @override
  String get apercuImpossible => 'No preview';

  @override
  String relectureTitre(Media m, int n) =>
      n > 0 ? '${nombre(m, n)} to delete' : 'Nothing to delete';
  @override
  String relectureAide(Media m) =>
      'Tap a ${_un(m)} to ${m == Media.video ? 'play' : 'enlarge'} it, or '
      '“Keep” to take it off the list.';
  @override
  String get voirLaSuite => 'See more';
  @override
  String get attenteTelephone => 'Waiting for the phone…';
  @override
  String supprimerNombre(Media m, int n, int octets) =>
      'Delete ${nombre(m, n)}, about ${poids(octets)}';
  @override
  String dernieresCopies(int n) => n > 1
      ? 'Warning: $n photos may be last copies. Their similar photos are '
            'already deleted.'
      : 'Warning: one photo may be a last copy. Its similar photos are already '
            'deleted.';
  @override
  String pasAffichees(Media m, int n) =>
      '${nombre(m, n)} not displayed yet: ${n == 1 ? 'it' : 'they'} will not '
      'be deleted. Scroll up to see ${_les(n)}.';
  @override
  String versLaCorbeille(int n) =>
      '${n == 1 ? 'It' : 'They'} will go to your phone’s trash. You will still '
      'be able to get ${_les(n)} back.';
  @override
  String get regardezTout => 'Look through the whole list before deleting.';
  @override
  String sauvegardeTitre(Media m) => 'Are your ${_des(m)} backed up?';
  @override
  String sauvegardeTexte(Media m) =>
      'If Google Photos or another service backs up your gallery, a ${_un(m)} '
      'deleted here may stay in your account and still show up there, or '
      'disappear from it too. The app can’t check this. If in doubt, start '
      'with a single ${_un(m)}.';
  @override
  String get sauvegardeCompris => 'I understand, continue';
  @override
  String get echecMemoire =>
      'Nothing was deleted: the app can’t save. Free up a little space, then '
      'try again.';
  @override
  String get echecSuppression =>
      'The deletion didn’t work. Your list is unchanged.';
  @override
  String get rienSupprimeListe =>
      'Nothing was deleted. Your list is unchanged.';
  @override
  String introuvables(Media m) =>
      'These ${_des(m)} can’t be found or have changed. Nothing was deleted.';

  @override
  String bilanTitre(int octets) => 'About ${poids(octets)} in the trash';
  @override
  String get bilanRien => 'Nothing was deleted';
  @override
  String get bilanAVerifier => 'Check this deletion';
  @override
  String bilanCorbeille(Media m, int n) =>
      '${nombre(m, n)} you can still get back. The space is not free yet: it '
      'will be once your phone’s trash is emptied.';
  @override
  String copieEnLigne(Media m) =>
      'Still seeing a ${_un(m)} in Google Photos? It is probably the online '
      'copy, which the app can’t remove. Deleting it in Google Photos also '
      'removes it from your account and your other devices.';
  @override
  String bilanIncertaines(Media m, int n) =>
      '${nombre(m, n)}: the phone accepted, but the app couldn’t check. Look '
      'in your gallery.';
  @override
  String bilanRestees(Media m, int n) =>
      '${nombre(m, n)}: not deleted. Still in your list.';
  @override
  String bilanDernieres(Media m, int n) =>
      '${nombre(m, n)}: kept, because the one you wanted to keep instead is no '
      'longer in your gallery.';
  @override
  String bilanIntrouvables(Media m, int n) =>
      '${nombre(m, n)}: not found or changed, so left alone.';
  @override
  String voirCorbeille(Media m) => 'See the trash or restore a ${_un(m)}';

  @override
  String corbeilleTitre(Media m, int n) =>
      n > 0 ? '${nombre(m, n)} in the trash' : 'Nothing in the trash';
  @override
  String corbeilleAide(int n, String effacement) =>
      '$effacement To save ${n > 1 ? 'one' : 'it'}, tap “Restore”: it goes '
      'back to your gallery.';
  @override
  String corbeilleVide(Media m) =>
      'This screen shows the ${_des(m)} deleted with this app that you can '
      'still get back.';
  @override
  String effacement(int n, {DateTime? premiere, DateTime? derniere}) {
    final debut = 'Android erases ${_les(n)} on its own';
    if (premiere == null || derniere == null) {
      return '$debut, usually after 30 days.';
    }
    return jour(premiere) == jour(derniere)
        ? '$debut, around ${jour(premiere)}.'
        : '$debut, roughly between ${jour(premiere)} and ${jour(derniere)}.';
  }

  @override
  String get toutReprendre => 'Restore all';
  @override
  String get reprendre => 'Restore';
  @override
  String reprendreDu(Media m, DateTime d) =>
      'Restore the ${_un(m)} from ${jour(d)}';
  @override
  String deRetour(Media m, int n) => '${nombre(m, n)} back in your gallery.';
  @override
  String get rienChange => 'Nothing has changed.';
  @override
  String rendreLaPlace(Media m, int n, int octets) =>
      'To free up the space right away, about ${poids(octets)}. You will no '
      'longer be able to get ${n == 1 ? 'this ${_un(m)}' : 'these ${_des(m)}'} '
      'back.';
  @override
  String supprimerDefinitivement(Media m, int n) =>
      'Permanently delete ${nombre(m, n)}';
  @override
  String get laisserDansCorbeille => 'Leave in the trash';
  @override
  String misesDeCote(Media m, int n) => '${nombre(m, n)} held back';
  @override
  String misesDeCoteTexte(Media m, int n) =>
      'You had kept a similar ${_un(m)}, but it is no longer in your gallery. '
      '${n > 1 ? 'These may be the last copies' : 'This may be the last copy'}. '
      'A permanent deletion can’t be undone.';
  @override
  String get supprimerQuandMeme => 'Delete anyway';
  @override
  String laLaisser(int n) => 'Leave ${_les(n)}';
  @override
  String libereCetteFois(int octets) =>
      'About ${poids(octets)} freed this time.';
  @override
  String get rienDefinitif => 'Nothing was permanently deleted.';
  @override
  String libereEnTout(int octets, {required bool ensemble}) =>
      'About ${poids(octets)} freed in total'
      '${ensemble ? ', photos and videos together' : ''}';

  @override
  String get aVerifier => 'To review';
  @override
  String listeVide(Media m) => 'No ${_des(m)} in your list';
  @override
  String listeAVerifier(Media m, int n, int octets) =>
      '${nombre(m, n)}, about ${poids(octets)}, still on your phone';
  @override
  String get dansLaCorbeille => 'In the trash';
  @override
  String corbeilleSansRien(Media m) => 'No ${_des(m)}';
  @override
  String corbeilleContenu(Media m, int n, int octets) =>
      '${nombre(m, n)}, about ${poids(octets)}. To restore a ${_un(m)} or free '
      'up the space';
  @override
  String get placeLiberee => 'Space freed';
  @override
  String get aucuneVideoATrier => 'No videos to sort';
  @override
  String get videosTriees => 'All your videos are sorted';
  @override
  String get continuerTri => 'Continue sorting';
  @override
  String get aucuneVideoEnAttente => 'No video is waiting for your decision';
  @override
  String videosAVoir(int n) =>
      '${nombre(Media.video, n)} to review, largest first';
  @override
  String get videosChoisies => 'The app only sees the videos you chose';
  @override
  String get videosGardees => 'Videos kept';
  @override
  String get videosPlusLourdes => 'Often larger than photos';
  @override
  String get chargement => 'Loading…';
  @override
  String get pasAccessibles => 'Not accessible';
  @override
  String videosRestantes(int n) =>
      n > 0 ? '${nombre(Media.video, n)} to review' : 'None to review';

  @override
  String get suggestions => 'These too?';
  @override
  String get suggestionsDetail => 'What the app suggests you mark';
  @override
  String get suggestionsAide =>
      'They look like what you mark for deletion. Nothing is chosen in '
      'advance.';
  @override
  String get ecarter => 'Mark';
  @override
  String get ecartee => 'Marked';
  @override
  String rechercheEnCours(int vues, int total) =>
      'Searching: $vues of $total photos looked at. Keep this screen open.';
  @override
  String suggestionsNombre(int n, {required bool encore}) => n == 0
      ? encore
            ? 'No suggestions yet.'
            : 'No suggestions. They will come with your next choices.'
      : n == 1
      ? '1 suggestion'
      : '$n suggestions';
  @override
  String mettreDansLaListeDu(DateTime d) =>
      'Put the photo from ${jour(d)} in the list';
  @override
  String sortirDeLaListeDu(DateTime d) =>
      'Take the photo from ${jour(d)} out of the list';

  @override
  String get habitudes => 'Your habits';
  @override
  String get habitudesDetail => 'What the app has learned from your choices';
  @override
  String get habitudesAide =>
      'The app learns from your choices, on this phone only.';
  @override
  String get ceQuiCompte => 'What counts and what doesn’t';
  @override
  String get ceQuiCompteTexte =>
      'Marking a photo for deletion puts it in the list to delete. '
      'Screenshots are counted. Other photos are compared with the ones you '
      'marked for deletion or kept. Choices made in a group of similar photos '
      'or in “These too?” don’t count.';
  @override
  String type(TypePhoto type) => switch (type) {
    TypePhoto.capture => 'screenshots',
    TypePhoto.autre => 'other photos',
  };
  @override
  String get signaler => 'Point them out to me';
  @override
  String get nePlusSignaler => 'Stop pointing them out';
  @override
  String ecartees(int n) => 'marked for deletion';
  @override
  String gardees(int n) => 'kept';
  @override
  String encoreDesChoix(int n) =>
      '$n more ${n == 1 ? 'choice' : 'choices'} before the app can point them '
      'out.';
  @override
  String get choixVarient => 'Your choices vary, so no suggestions.';
  @override
  String get pasEncoreSur =>
      'The app checks its predictions against your choices. It is not sure '
      'enough yet to point out photos.';
  @override
  String get imagesIllisibles => 'Image analysis does not work on this phone.';
  @override
  String get suggestionsPossibles => 'Suggestions available, if you want them.';
  @override
  String suggestionsActives(TypePhoto type) => !type.parComptage
      ? 'Suggestions on, except for favorites, photos where the app sees a face '
            'and those with a QR code or barcode. It can miss a small face or '
            'one seen from the side.'
      : 'Suggestions on, except for favorites, screenshots less than 30 days old '
            'and those with a QR code or barcode, such as a ticket.';
  @override
  String suggestionsEnPause(TypePhoto type) => !type.parComptage
      ? 'The app is no longer sure enough: suggestions paused.'
      : 'You are keeping more and more of them: suggestions paused.';
  @override
  String get suggestionsCoupees => 'You turned these suggestions off.';
  @override
  String get oublierChoix => 'Forget these choices';
  @override
  String get toutOublier => 'Forget everything';
  @override
  String get toutOublierTitre => 'Forget everything?';
  @override
  String get toutOublierTexte =>
      'The app erases what it has learned and starts over. No photo is '
      'deleted. Your list to review and the trash don’t change.';

  @override
  String get videosQuestion => 'What about your videos?';
  @override
  String get videosPoids => 'A video is usually much larger than a photo.';
  @override
  String get ajouterVideos => 'Add my videos';
  @override
  String get videosTitre => 'Sort your videos too?';
  @override
  List<String> get videosTextes => const [
    'A video is usually much larger than a photo. The app shows them to you '
        'one by one, largest first.',
    'They stay on your phone. They have their own list, and nothing is deleted '
        'without your consent.',
    'If you already allowed all photos, your phone will not ask anything: the '
        'app will see your videos as soon as you tap “Add my videos”.',
    'You can also add them later from “Your photos”.',
  ];
  @override
  String get pasMaintenant => 'Not now';
  @override
  String get lire => 'Play';
  @override
  String get pause => 'Pause';
  @override
  String get couperSon => 'Mute';
  @override
  String get activerSon => 'Unmute';
  @override
  String get lectureImpossible =>
      'Can’t play here: you haven’t been able to see this video. It may be '
      'damaged, or stored online. Watch it in your gallery before deleting it.';
  @override
  String videosPasVues(Media m, int n) =>
      '${nombre(m, n)}: can’t play here, you haven’t seen ${_les(n)}. Look in '
      'your gallery before deleting.';

  @override
  String get langue => 'Language';
  @override
  String get langueDuTelephone => 'Phone language';
  @override
  String get confidentialite => 'Privacy';
  @override
  String get confidentialiteDetail => 'What the app reads and keeps';
  @override
  String get licences => 'Licenses';
  @override
  String get licencesDetail => 'Third-party software and models';
  @override
  String get licencesAide =>
      'The app contains models, a font and libraries made by others. Here are their licenses.';
  @override
  String get licencesModeles => 'Image models';
  @override
  String get licencesAutres => 'Other libraries';
  @override
  String get licencesAutresDetail => 'Flutter and the libraries in the app';
  @override
  List<Partie> get politique => const [
    (
      'In short',
      [
        'Your photos and videos stay on your phone. The app does not ask for '
            'Internet access. We receive no images and no information about '
            'you. There is no account, no advertising and no analytics.',
      ],
    ),
    (
      'What the app reads',
      [
        'With your permission, it reads the photos on your phone. It also '
            'reads your videos, only if you have added them. From Android 14, '
            'you can share only some of them.',
        'If you have already allowed access to all your photos, Android grants '
            'access to videos without showing anything. The app’s “Add my '
            'videos” button is therefore what collects your consent: without '
            'it, the app reads no videos.',
        'It reads the date, dimensions, size, folder and “favorite” mark, as '
            'well as the length of videos.',
        'Photos are analyzed on the phone to bring together those that look '
            'alike and compare their sharpness and brightness, to recognize '
            'those that look like the photos you mark for deletion, and to spot a QR code or barcode. The app remembers '
            'whether a photo shows a code, never what it contains. Videos are '
            'not analyzed.',
        'Except for screenshots, it also checks whether there is a face, so as '
            'not to suggest deleting that photo. It can miss a small face or '
            'one in profile. It does not recognize people and does not compare '
            'faces.',
        'It does not ask for the location saved in your photos.',
      ],
    ),
    (
      'What it keeps on your phone',
      [
        'Your choices, with the identifier, date and dimensions of each photo '
            'or video; what it has learned from your habits; for analyzed '
            'photos, a summary of 64 numbers, too short to see the picture '
            'again, and whether there is a face; the similar '
            'photos you sorted together; the list of what it moved to the '
            'trash; whether image analysis works on this phone; the videos it could not play; your answer about adding '
            'videos; the language you chose; which tips you have seen; for each folder you move photos to, its name and which photos to move there or leave in place.',
        'Temporary previews, erased when the app opens and after a permanent '
            'deletion.',
        'All this is stored in the app’s private space, without separate '
            'encryption, and is not part of Android’s automatic backup.',
      ],
    ),
    (
      'What is shared',
      ['The app sends nothing, neither to us nor to anyone else.'],
    ),
    (
      'Retention and erasure',
      [
        'Once a photo or video has been gone from the phone for 90 days, its '
            'choices are no longer linked to it: not its identifier, date or '
            'dimensions. The summary of its image can remain in what the app '
            'has learned, with the last 1,000 choices at most. If the app moved it to the '
            'trash, allow about five months after that moment. The cleanup '
            'takes place when the app opens. Totals and the approximate time '
            'of deletions remain. With access limited to certain photos, this '
            'period does not run.',
        '“Forget everything”, in “Your habits”, erases what the app has '
            'learned. What remains: your choices, including those for folders, the similar photos you '
            'sorted together, the trash list, the videos that can’t be '
            'played, whether image analysis works on this phone, the approximate time of deletions, your answer about '
            'adding videos, the language you chose and which tips you have '
            'seen.',
        'To erase everything, uninstall the app or clear its data in Android '
            'settings. Your photos and videos are not affected.',
      ],
    ),
    (
      'Deleting your photos and videos',
      [
        'Nothing goes without your confirmation in the Android window. A photo '
            'or video first goes to the phone’s trash. A permanent deletion '
            'requires a separate action and can’t be undone.',
        'If you move photos to a folder, they only change folders after you '
            'confirm in the Android window.',
        'If Google Photos or another service backs up your gallery, deleting '
            'something on the phone may leave that service’s copy in place or '
            'remove it too. The app does not control this behavior.',
      ],
    ),
  ];
}
