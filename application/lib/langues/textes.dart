import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../apprentissage.dart';
import '../conseils.dart';
import '../galerie.dart';
import '../gouts.dart';
import '../rangement.dart';
import '../semblables.dart';
import '../tri.dart' show Periode;
import 'anglais.dart';
import 'francais.dart';

/// Les langues proposées, dans l'ordre du réglage. Pour en ajouter une : écrire
/// une classe comme [Anglais], puis la nommer ici. Les écrans ne changent pas.
const langues = <Textes>[Francais(), Anglais()];

/// Pour un téléphone réglé dans une langue que l'on n'a pas.
const langueParDefaut = Anglais();

/// Un titre et ses paragraphes.
typedef Partie = (String titre, List<String> paragraphes);

/// Tous les textes visibles ou lus à voix haute. Les pluriels, les dates et les
/// tailles dépendent de la langue : chaque phrase entière est donc écrite ici,
/// jamais assemblée dans un écran.
abstract class Textes {
  const Textes();

  static Textes de(BuildContext context) =>
      Localizations.of<Textes>(context, Textes)!;

  /// Code de la langue, « fr ».
  String get code;

  /// Le nom de la langue dans cette langue.
  String get nom;

  // Dates, tailles et nombres.
  String jour(DateTime d);
  String poids(int octets);
  String nombre(Media m, int n);
  String dureeDe(String duree);
  String get dureeInconnue;

  // Boutons communs.
  /// Pour une vraie suppression. Pendant le tri, c'est [ecarter] : la photo va
  /// seulement dans la liste à vérifier.
  String get supprimer;
  String get garder;
  String get annuler;
  String get continuer;
  String get reessayer;
  String get annulerDernier;
  String vos(Media m);
  String choisirAutres(Media m);

  // Comment trier : l'essai du geste, les conseils et la page.
  String get essayerLeGeste;
  String get essaiTitre;
  String dessinDExemple(int n, int total);
  String get dessinSeul;
  String get essaiPasser;

  /// Une consigne : son début en gras, puis la suite.
  (String, String) get essaiFloue;
  (String, String) get essaiNette;
  (String, String) essaiVers(String dossier);
  String get essaiErreurFloue;
  String get essaiErreurNette;
  String essaiErreurVers(String dossier);
  String get dessinFlou;
  String get dessinNet;
  String get dessinBateau;
  String get boutonsCommeGeste;
  String get resterait;
  String get essaiRangerTitre;
  (String, String) get essaiRangerAide;
  List<String> get dossiersDExemple;
  String get essaiFini;
  String get rappelListe;
  String get rappelAnnuler;
  String get rappelPasser;
  String get rappelRanger;
  String get rappelRangerVerifier;
  String get rangerMesPhotos;
  (String, String) conseil(Conseil c);
  String get commentTrier;
  String get commentTrierDetail;
  String get commentTrierAide;
  String get essaiTrier;
  String get essaiRanger;

  /// Le nom de l'option, puis une phrase ou deux.
  (String, String) get aideAnnuler;
  (String, String) get aidePasser;
  (String, String) get aideMelanger;
  (String, String) get aidePeriode;
  (String, String) get aideSemblables;
  (String, String) get aideVideos;
  (String, String) get aideRanger;
  (String, String) get aideSupprimer;

  /// L'IA, en cinq phrases. Ne dire que ce que l'application fait.
  String get iaTitre;
  String get iaApprend;
  String get iaSignale;
  String get iaSeTrompe;
  String get iaSurLeTelephone;
  String get iaArreter;

  // Ranger dans un dossier.
  String get ranger;
  String get rangerDetail;
  String get rangerAide;
  String get rangerSansPlace;
  String get dossierSauvegarde;
  String deplacementEnCours(int faites, int total);
  String get nouveauDossier;
  String get nomDuDossier;
  String get dossierDansImages;
  String get creerEtCommencer;
  String defautNom(DefautNom d);
  String get dossierVide;
  String aDeplacer(int n);
  String versDossier(String nom);
  String get laisserIci;
  String get deplacer;
  String get rienDeplaceSansAccord;
  String get toutVuPourDossier;
  String rienAProposer(String nom);
  String get autreDossier;
  String photosVers(int n, String nom);
  String get rienADeplacer;
  String get verifierRangementAide;
  String get resteIci;
  String laisserIciDu(DateTime d);
  String deplacerDu(DateTime d);
  String deplacerNombre(int n);
  String get confirmationTelephone;
  String get rienDeplace;
  String get deplacementIncertain;
  String photosDans(int n, String nom);
  String pasDeplacees(int n);
  String continuerAvec(String nom);
  String get terminer;

  // Accueil, refus, erreurs.
  String get accueilTitre;
  List<String> get accueilTextes;
  String get commencer;
  String refusTitre(Media m);
  List<String> refusTextes(Media m);
  String get ouvrirReglages;
  String get continuerAvecPhotos;
  String erreurTitre(Media m);
  String erreurTexte(Media m);
  String get panneMemoire;
  String get revenirAuxPhotos;

  // Tri.
  String environ(int octets);
  String encoreAVoir(int n);
  String mediaDu(Media m, DateTime d);
  String get passer;
  String get melanger;

  /// Le retour à l'ordre des dates, sur le même bouton.
  String get parDate;
  String get rienSansConfirmation;
  String listeEnCours(Media m, int n, int octets);
  String get verifier;
  String triFini(Media m);
  String triFiniTexte(Media m, int aConfirmer);
  String get verifierEtSupprimer;

  // La période à trier.
  String get periode;

  /// « août 2025 » ou « 2025 ».
  String nomPeriode(Periode p);
  String get periodeTitre;
  String get periodeAide;
  String get touteLaGalerie;
  String touteLAnnee(int annee);
  String resteATrier(int n);
  String periodeTriee(String periode);
  String resteAilleurs(int n);
  String get autrePeriode;
  String get trierToute;
  String suggestionsPeriode(String periode);

  // Suggestions.
  String questionTitre(TypePhoto type);
  String questionTexte(TypePhoto type, Comptage c);
  String get questionOui;
  String get questionNon;
  String get suggestion;
  String suggestionRaison(TypePhoto type, Comptage c);
  String suggestionRessemblance(Ressemblance r);

  /// La raison affichée avec une suggestion, quelle qu'elle soit.
  String raison(TypePhoto type, Raison raison) => switch (raison) {
    final Ressemblance r => suggestionRessemblance(r),
    final Comptage c => suggestionRaison(type, c),
    _ => '',
  };
  String get corriger;

  // Photos semblables.
  String photosSemblables(int n);
  String get glisserChacune;
  String get uneParUne;
  String voirEnsemble(int n);
  String photoSur(int numero, int total);
  String vignette(int numero, {bool? supprimer});
  String ecarterLes(int n);
  String garderLes(int n);
  String garderEtEcarter(int gardees, int ecartees);
  String agrandirNumero(int numero);

  /// Sur une photo du groupe.
  String avisPhoto(Set<Remarque> remarques, {required bool meilleure});

  /// La même chose en une phrase, photo seule à l'écran. Vide sans constat.
  String avisPhrase(Avis avis, int place);

  /// Sous le groupe : la meilleure et pourquoi, ou aucune.
  String avisGroupe(Avis avis);

  // Grilles et aperçus.
  String lireDu(DateTime d);
  String agrandirDu(DateTime d);
  String garderDu(Media m, DateTime d);
  String ecarterDu(Media m, DateTime d);
  String get apercuImpossible;

  // Relecture.
  String relectureTitre(Media m, int n);
  String relectureAide(Media m);
  String get voirLaSuite;
  String get attenteTelephone;
  String supprimerNombre(Media m, int n, int octets);
  String dernieresCopies(int n);
  String pasAffichees(Media m, int n);
  String versLaCorbeille(int n);
  String get regardezTout;
  String sauvegardeTitre(Media m);
  String sauvegardeTexte(Media m);
  String get sauvegardeCompris;
  String get echecMemoire;
  String get echecSuppression;
  String get rienSupprimeListe;
  String introuvables(Media m);

  // Bilan.
  String bilanTitre(int octets);
  String get bilanRien;
  String get bilanAVerifier;
  String bilanCorbeille(Media m, int n);

  /// Une photo supprimée du téléphone peut rester visible dans Google Photos.
  String copieEnLigne(Media m);
  String bilanIncertaines(Media m, int n);
  String bilanRestees(Media m, int n);
  String bilanDernieres(Media m, int n);
  String bilanIntrouvables(Media m, int n);
  String voirCorbeille(Media m);

  // Corbeille.
  String corbeilleTitre(Media m, int n);
  String corbeilleAide(int n, String effacement);
  String corbeilleVide(Media m);

  /// Quand le téléphone effacera [n] photos. Sans date : le délai habituel.
  String effacement(int n, {DateTime? premiere, DateTime? derniere});
  String get toutReprendre;
  String get reprendre;
  String reprendreDu(Media m, DateTime d);
  String deRetour(Media m, int n);
  String get rienChange;
  String rendreLaPlace(Media m, int n, int octets);
  String supprimerDefinitivement(Media m, int n);
  String get laisserDansCorbeille;
  String misesDeCote(Media m, int n);
  String misesDeCoteTexte(Media m, int n);
  String get supprimerQuandMeme;
  String laLaisser(int n);
  String libereCetteFois(int octets);
  String get rienDefinitif;

  /// Sans point final. [ensemble] : photos et vidéos ont libéré de la place.
  String libereEnTout(int octets, {required bool ensemble});

  // Vos photos, vos vidéos.
  String get aVerifier;
  String listeVide(Media m);
  String listeAVerifier(Media m, int n, int octets);
  String get dansLaCorbeille;
  String corbeilleSansRien(Media m);
  String corbeilleContenu(Media m, int n, int octets);
  String get placeLiberee;
  String get aucuneVideoATrier;
  String get videosTriees;
  String get continuerTri;
  String get aucuneVideoEnAttente;
  String videosAVoir(int n);
  String get videosChoisies;
  String get videosGardees;
  String get videosPlusLourdes;
  String get chargement;
  String get pasAccessibles;
  String videosRestantes(int n);

  // Habitudes.
  String get habitudes;
  String get habitudesDetail;
  String get habitudesAide;
  String get ceQuiCompte;
  String get ceQuiCompteTexte;
  String type(TypePhoto type);
  String get signaler;
  String get nePlusSignaler;
  String ecartees(int n);
  String gardees(int n);
  String encoreDesChoix(int n);
  String get choixVarient;
  String get pasEncoreSur;
  String get imagesIllisibles;
  String get suggestionsPossibles;
  String suggestionsActives(TypePhoto type);
  String suggestionsEnPause(TypePhoto type);
  String get suggestionsCoupees;
  String get oublierChoix;
  String get toutOublier;
  String get toutOublierTitre;
  String get toutOublierTexte;

  // Suggestions de toute la galerie.
  String get suggestions;
  String get suggestionsDetail;
  String get suggestionsAide;
  String rechercheEnCours(int vues, int total);
  String suggestionsNombre(int n, {required bool encore});
  String get ecarter;
  String get ecartee;
  String mettreDansLaListeDu(DateTime d);
  String sortirDeLaListeDu(DateTime d);

  // Ajout des vidéos et lecteur.
  String get videosQuestion;
  String get videosPoids;
  String get ajouterVideos;
  String get videosTitre;
  List<String> get videosTextes;
  String get pasMaintenant;
  String get lire;
  String get pause;
  String get couperSon;
  String get activerSon;
  String get lectureImpossible;
  String videosPasVues(Media m, int n);

  // Réglages.
  String get langue;
  String get langueDuTelephone;
  String get confidentialite;
  String get confidentialiteDetail;
  String get licences;
  String get licencesDetail;
  String get licencesAide;
  String get licencesModeles;
  String get licencesAutres;
  String get licencesAutresDetail;

  /// À modifier en même temps que marketing/politique-confidentialite.md.
  List<Partie> get politique;
}

/// Charge les textes de la langue affichée.
class ChargeurTextes extends LocalizationsDelegate<Textes> {
  const ChargeurTextes();

  static Textes pour(Locale locale) =>
      langues.where((l) => l.code == locale.languageCode).firstOrNull ??
      langueParDefaut;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<Textes> load(Locale locale) =>
      // Immédiat : pas d'écran vide au changement de langue.
      SynchronousFuture(pour(locale));

  @override
  bool shouldReload(ChargeurTextes ancien) => false;
}
