# Préparer le fichier pour Google Play, sous Windows

Étapes techniques seulement. Les frais, le nom public et les tests obligatoires sont dans `marketing/publier-test-google-play.md`. **Le script n'envoie rien : c'est vous qui déposez le fichier.**

## 1. Avant le premier envoi : ce qui devient définitif

| Élément | Aujourd'hui | Ensuite |
|---|---|---|
| Identifiant | `io.github.wezord.swipe_photos` | **Ne change plus jamais.** Il est visible dans l'adresse de la fiche et contient votre pseudonyme GitHub. Pour un autre, le dire avant le premier envoi |
| Numéro de version | `0.3.3+5001` dans `application/pubspec.yaml` | Le nombre après `+` doit augmenter à chaque envoi. Un numéro envoyé ne se réutilise pas. Le texte avant `+` est libre |
| Clé | À créer, étape 2 | C'est la clé d'envoi. Avec la signature gérée par Google, elle peut être remplacée si elle est perdue |

Le nom affiché, l'icône et les textes restent modifiables.

## 2. Créer la clé, une seule fois

1. Dans l'Explorateur, ouvrir le dossier du projet, celui qui contient `application` et `securite`.
2. Cliquer dans la barre d'adresse, écrire `powershell`, puis Entrée.
3. Coller cette ligne, en remplaçant `DOSSIER_PRIVE` par un dossier à vous, hors du projet :

```
powershell -ExecutionPolicy Bypass -File securite\google-play.ps1 cle -Dossier "DOSSIER_PRIVE"
```

4. Choisir un mot de passe et le taper deux fois. Rien ne s'affiche pendant la frappe, c'est normal.
5. Faire tout de suite les sauvegardes de `signature.md`, section 3.

Le script crée la clé et la déclare dans `application\android\key.properties`, ignoré par Git. Ce fichier contient le mot de passe en clair : **ne l'envoyer à personne, même pas à un agent.** Le script refuse de remplacer une clé existante.

## 3. Fabriquer le fichier

Dans la même fenêtre, en remplaçant `DOSSIER_OUTILS` par le dossier qui contient Flutter et le SDK Android :

```
powershell -ExecutionPolicy Bypass -File securite\google-play.ps1 compiler -Outils "DOSSIER_OUTILS"
```

Compter plusieurs minutes. Le script contrôle les autorisations, la version d'Android visée et la signature. À la fin, il affiche « prête à envoyer » et le chemin du fichier :

`application\build\app\outputs\bundle\release\app-release.aab`

S'il affiche « ARRÊT », ne rien envoyer : la raison est écrite à côté. Sans clé, ou avec la clé de test, la compilation est refusée.

## 4. L'envoyer

1. Dans la Play Console, créer l'application, puis ouvrir **Test interne** et créer une version.
2. Pour la signature, laisser Google créer la clé de l'application. C'est le choix conseillé : la vôtre reste remplaçable. En contrepartie, un APK reçu hors de Google Play ne pourra pas être mis à jour par Google Play.
3. Déposer `app-release.aab`.

**Sur votre téléphone**, la version d'essai actuelle devra être désinstallée avant d'installer celle de Google Play. Vos choix et vos habitudes seront perdus, pas vos photos. Vérifier d'abord la corbeille et la liste à supprimer.

## 5. Pour chaque nouvelle version

Augmenter le nombre après `+` dans `application/pubspec.yaml` (5002, 5003…), puis refaire les étapes 3 et 4. La clé reste la même.
