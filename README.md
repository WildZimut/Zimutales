# Zimutales

Liseuse Android de **livres générés par IA** (WildZimut). Zimut + tales : chaque
livre est une histoire écrite pour vous, générée localement ou via l'API Mistral.

## Fonctionnalités (v0.1.0)

- **Bibliothèque** : livres sauvegardés localement, progression de lecture reprise.
- **Création** : titre, type (standard / interactif), genre, style, mots-clés, synopsis,
  nombre de pages (plafond réglable, 30 par défaut).
- **Profil** : nom + option « être le héros » du livre.
- **Lecteur confort** : thèmes blanc papier / sépia / gris / nuit, taille de texte 15-24 px,
  interligne 1.75 ; livres interactifs avec choix en fin de page et retour au dernier choix.
- **Génération IA** : clé API Mistral **BYOK** (stockée uniquement sur l'appareil, dans
  Réglages). Sans clé, génération simulée 100 % locale.

## Installation

Téléchargez le dernier **APK** dans les [Releases](../../releases) et installez-le
(autoriser « sources inconnues »). Le fichier **AAB** est destiné au Play Store.

Réglages → collez votre clé API Mistral pour générer les livres via l'API réelle
(`api.mistral.ai`, modèle `mistral-small-latest` par défaut).

## Développement

```bash
flutter pub get
flutter test
flutter run
```

Stack : Flutter/Dart (3.24.4), persistance `shared_preferences`, appels réseau `http`.
La permission `INTERNET` est déclarée dans le manifest **main** (les APK release en
ont besoin pour l'API).

## CI/CD

`.github/workflows/build-apk.yml` : à chaque push sur `main` (et PR), tests bloquants,
puis build **APK release + AAB release**, vérification de la permission INTERNET dans
l'APK, et publication des deux fichiers dans la **Release** `v<version>`. Signature :
secrets `ANDROID_KEYSTORE_BASE64` / `_ALIAS` / `_PASSWORD` (keystore PKCS12), sinon repli
clé debug avec avertissement.
