#!/usr/bin/env bash
# Contrôle un APK avant de le distribuer : autorisations, réglages, signature.
# Usage : ANDROID_HOME=... securite/verifier_apk.sh fichier.apk
set -euo pipefail

apk=$1
outils=$(ls -d "$(cygpath -u "$ANDROID_HOME" 2>/dev/null || echo "$ANDROID_HOME")"/build-tools/* | sort -V | tail -1)
paquet=io.github.wezord.photolege
permises="android.permission.READ_EXTERNAL_STORAGE
android.permission.READ_MEDIA_IMAGES
android.permission.READ_MEDIA_VIDEO
android.permission.READ_MEDIA_VISUAL_USER_SELECTED
android.permission.INTERNET
android.permission.ACCESS_NETWORK_STATE
$paquet.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION"
echecs=0
dire() { echo "$1 : $2"; [ "$1" = OK ] || echecs=$((echecs + 1)); }

autorisations=$("$outils/aapt2" dump permissions "$apk" | tr -d '\r' |
  sed -n "s/^uses-permission[^:]*: name='\([^']*\)'.*/\1/p")
[ -n "$autorisations" ] || { echo "ÉCHEC : autorisations illisibles"; exit 1; }
en_trop=$(grep -vxF "$permises" <<<"$autorisations" || true)
[ -z "$en_trop" ] && dire OK "photos, vidéos et réseau pour l'annonce, sans identifiant publicitaire" ||
  dire ÉCHEC "autorisations en trop : $(tr '\n' ' ' <<<"$en_trop")"

manifeste=$("$outils/aapt2" dump xmltree "$apk" --file AndroidManifest.xml | tr -d '\r')
grep -q 'debuggable.*=true' <<<"$manifeste" &&
  dire ÉCHEC "version de débogage" || dire OK "version non débogable"
grep -q 'allowBackup.*=false' <<<"$manifeste" &&
  dire OK "pas de sauvegarde automatique" || dire ÉCHEC "sauvegarde automatique permise"

grep -q 'ca-app-pub-3940256099942544' <<<"$manifeste" &&
  echo "À SAVOIR : annonces d'essai de Google, sans revenu"

signeur="$outils/apksigner"
[ -f "$signeur" ] || signeur="$outils/apksigner.bat"
certificat=$("$signeur" verify --print-certs "$apk" | tr -d '\r')
grep -q 'CN=Android Debug' <<<"$certificat" &&
  dire ÉCHEC "signé avec la clé de test" || dire OK "clé de publication"
grep 'SHA-256' <<<"$certificat" | head -1

[ "$echecs" -eq 0 ]
