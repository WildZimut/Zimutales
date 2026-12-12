# Zimutales

Liseuse Android de **livres générés par IA** (WildZimut). Zimut + tales : chaque
livre est une histoire écrite pour vous, générée localement ou via l'API Mistral.

## Fonctionnalités (v0.2.0)

- **Bibliothèque** : livres sauvegardés localement, progression de lecture reprise.
- **Création** : titre, type (standard / interactif), genre, style, mots-clés, synopsis,
  nombre de pages (plafond réglable, 30 par défaut).
- **Style Bande dessinée** : chaque page est une planche d'une case, illustrée par l'IA
  (une image par page, plafond de 30 pages). L'utilisateur laisse l'IA **libre du style
  graphique**, ou lui fournit jusqu'à 3 **images modèles** dont le style est repris.
- **Profil** : nom + option « être le héros » du livre.
- **Lecteur confort** : thèmes blanc papier / sépia / gris / nuit, taille de texte 15-24 px,
  interligne 1.75 ; livres interactifs avec choix en fin de page et retour au dernier choix.
- **Génération IA** : clé API Mistral **BYOK** (stockée uniquement sur l'appareil, dans
  Réglages), avec **choix du modèle** de texte et du modèle d'illustration parmi les modèles
  hébergés par Mistral. Sans clé, génération simulée 100 % locale.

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

Stack : Flutter/Dart (3.24.4), persistance `shared_preferences`, appels réseau `http`,
planches écrites sur le disque via `path_provider`, choix des images modèles via
`image_picker`. La permission `INTERNET` est déclarée dans le manifest **main** (les APK
release en ont besoin pour l'API).

### Génération des planches (bande dessinée)

L'API Mistral n'expose pas d'endpoint « text to image » direct : les images passent par
l'outil intégré `image_generation` d'un agent.

1. `POST /v1/agents` — un agent « Zimutales illustrateur » est créé **une seule fois par
   modèle** (identifiant mis en cache sur l'appareil).
2. `POST /v1/conversations` — un prompt par page (une case, cadrage téléphone, **sans
   texte** : les répliques restent dans la page).
3. `GET /v1/files/{id}/content` — téléchargement de l'image, enregistrée dans
   `illustrations/` du dossier de données de l'app.

Si l'utilisateur choisit des **images modèles**, elles sont d'abord analysées par le modèle
de vision (`/v1/chat/completions`, images en data URL base64) pour en extraire une consigne
de style, ajoutée à chaque prompt. La génération s'arrête après 3 échecs consécutifs et
replie sur des pages sans illustration.

Les modèles proposés dans les réglages sont définis dans `lib/models.dart`
(`modelesTexteMistral`, `modelesImageMistral`) : tous hébergés par Mistral.

## CI/CD

`.github/workflows/build-apk.yml` : à chaque push sur `main` (et PR), tests bloquants,
puis build **APK release + AAB release**, vérification de la permission INTERNET dans
l'APK, et publication des deux fichiers dans une **Release** :

- push sur `main` → Release `v<version>` (marquée *Latest*, publiable Play Store) ;
- pull request → **pré-version** `v<version>-pr<N>`, pour installer l'APK de test
  directement sans compte GitHub (les artefacts Actions, eux, se téléchargent en zip
  après connexion).

Signature : secrets `ANDROID_KEYSTORE_BASE64` / `_ALIAS` / `_PASSWORD` (keystore PKCS12),
sinon repli clé debug avec avertissement.
