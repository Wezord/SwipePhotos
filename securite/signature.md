# Préparer la clé de publication

La clé prouve que chaque mise à jour vient bien de nous. Elle se crée une seule fois. **Ni la clé ni ses mots de passe ne vont dans le dépôt, un message ou une capture d'écran.**

**Sous Windows, suivre plutôt `envoyer-sur-google-play.md`** : un script fait les étapes 1 et 2. Ne pas faire les deux, cela créerait deux clés.

## 1. Créer la clé, hors du dépôt

Choisir un dossier privé, puis lancer cette commande. Elle demande le mot de passe au clavier : ne pas l'écrire dans la commande.

```
keytool -genkeypair -v -keystore CHEMIN_PRIVE/publication.jks -alias publication -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Swipe Photo"
```

Le nom donné dans `-dname` est visible dans chaque APK : ne pas y mettre de nom réel.

## 2. La déclarer sur le PC qui compile

Créer `application/android/key.properties`, ignoré par Git, avec des `/` dans le chemin :

```
storeFile=CHEMIN_PRIVE/publication.jks
storePassword=...
keyAlias=publication
keyPassword=...
```

`keytool` utilise le même mot de passe pour les deux lignes. Sans ce fichier, la compilation reprend la clé de test.

## 3. La sauvegarder

Garder deux copies chiffrées hors du PC, et le mot de passe dans un gestionnaire de mots de passe. Hors du Play Store, une clé perdue interdit toute mise à jour. Sur le Play Store, activer « Signature d'application Play » : la clé d'envoi peut alors être remplacée.

## 4. Changer de clé

Android refuse une mise à jour signée autrement. Il faudra désinstaller la version d'essai : ses choix et ses habitudes seront perdus, les photos restent. **Mieux vaut donc changer avant de trier une vraie galerie.** Vérifier d'abord la corbeille : ses photos n'y seront plus suivies par l'application.
