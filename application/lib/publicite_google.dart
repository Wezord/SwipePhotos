import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'publicite.dart';

/// Annonce d'essai de Google, sans revenu. À remplacer, avec l'identifiant du
/// manifeste, par ceux du compte du porteur du projet.
/// https://developers.google.com/admob/flutter/test-ads
const _bloc = 'ca-app-pub-3940256099942544/9214589741';

/// Pour essayer la fenêtre européenne sur un téléphone simulé :
/// `--dart-define=ESSAI_EUROPE=true`. Sans effet sur un vrai téléphone.
const _essaiEurope = bool.fromEnvironment('ESSAI_EUROPE');

/// AdMob. Le seul fichier qui parle à la régie.
class RegieGoogle implements Regie {
  static const _accord = MethodChannel('photolege/accord');
  Future<void>? _demarrage;

  @override
  Future<void> actualiser() {
    final fini = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(
        consentDebugSettings: _essaiEurope
            ? ConsentDebugSettings(
                debugGeography: DebugGeography.debugGeographyEea,
              )
            : null,
      ),
      () => fini.isCompleted ? null : fini.complete(),
      (e) => fini.isCompleted ? null : fini.completeError(e.message),
    );
    return fini.future.timeout(const Duration(seconds: 15));
  }

  static void _verifier(FormError? e) {
    if (e != null) throw StateError(e.message);
  }

  @override
  Future<void> demanderAccord() =>
      _attendre(ConsentForm.loadAndShowConsentFormIfRequired);

  @override
  Future<void> modifierChoix() => _attendre(ConsentForm.showPrivacyOptionsForm);

  Future<void> _attendre(
    Future<void> Function(OnConsentFormDismissedListener) montrer,
  ) async {
    FormError? erreur;
    await montrer((e) => erreur = e);
    _verifier(erreur);
  }

  @override
  Future<bool> choixModifiable() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<bool> annoncesPermises() async {
    if (!await ConsentInformation.instance.canRequestAds()) return false;
    final a = await _accord.invokeMapMethod<String, Object?>('lire') ?? {};
    String texte(String cle) => a[cle] as String? ?? '';
    return accordSuffisant(
      rgpd: a['rgpd'] as int?,
      buts: texte('buts'),
      interets: texte('interets'),
      partenaires: texte('partenaires'),
      partenairesInterets: texte('partenairesInterets'),
    );
  }

  Future<void> _demarrer() async {
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(maxAdContentRating: MaxAdContentRating.g),
    );
    await _accord.invokeMethod<void>('sansIdentifiantMaison');
    await MobileAds.instance.initialize();
  }

  @override
  Future<Annonce?> charger() async {
    // Jamais avant l'accord : c'est le premier contact avec le kit d'annonces.
    await (_demarrage ??= _demarrer());
    final fini = Completer<Annonce?>();
    final banniere = BannerAd(
      size: AdSize.banner,
      adUnitId: _bloc,
      // Rien d'autre : ni mot-clé, ni adresse de contenu.
      request: const AdRequest(nonPersonalizedAds: true),
      listener: BannerAdListener(
        // Rappelé si Google renouvelle l'annonce : seule la première compte.
        onAdLoaded: (ad) {
          if (!fini.isCompleted) fini.complete(_Banniere(ad as BannerAd));
        },
        onAdFailedToLoad: (ad, erreur) {
          ad.dispose();
          if (!fini.isCompleted) fini.complete(null);
        },
      ),
    );
    await banniere.load();
    return fini.future;
  }
}

class _Banniere implements Annonce {
  _Banniere(this._ad);
  final BannerAd _ad;

  @override
  late final Widget vue = SizedBox(
    width: _ad.size.width.toDouble(),
    height: _ad.size.height.toDouble(),
    child: AdWidget(ad: _ad),
  );

  @override
  void liberer() => _ad.dispose();
}
