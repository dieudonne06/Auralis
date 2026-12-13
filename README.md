# Auralis

Lecteur de musique multiplateforme (Android, iOS, Linux, Windows) pensé comme une
scène d'écoute immersive : pochettes plein cadre, visualiseur réactif, paroles
synchronisées et quatre ambiances de couleurs.

L'interface et les contenus sont en français.

## Aperçu

- **Lecteur immersif** : pochette dominante, visualiseur audio animé, transport
  complet (lecture/pause, précédent/suivant, aléatoire, répétition), vitesse de
  lecture et minuterie de sommeil.
- **Bibliothèque** : morceaux de démonstration, import de fichiers locaux
  (MP3, FLAC, WAV, M4A, OGG, OPUS…), favoris, recherche et tri.
- **Découverte** : recherche en ligne de morceaux et d'artistes via Deezer et
  iTunes, lecture d'extraits de 30 secondes.
- **Fiche artiste** : biographie locale, discographie en ligne et image d'artiste
  récupérée sur Internet.
- **Paroles** : récupération automatique via [LRCLIB](https://lrclib.net),
  affichage synchronisé, import manuel d'un fichier `.lrc` ou `.txt`.
- **Égaliseur Studio** : 5 bandes appliquées au moteur audio (mpv), presets et
  réglages fins.
- **Thèmes** : Cobalt, Solaris, Aurora et Ivory, en mode sombre ou clair, avec
  typographie Space Grotesk / Geist / Space Mono embarquée.
- **Desktop** : barre latérale, panneau « En lecture » (paroles, file, EQ) et
  mini-lecteur persistant.
- **Mobile** : navigation par onglets, mini-lecteur et mise en page adaptative.

## Stack

| Domaine | Choix |
| --- | --- |
| UI | Flutter 3.x, Material 3, `provider` |
| Audio | `media_kit` + `media_kit_libs_audio` (mpv/libmpv) |
| Persistance | `shared_preferences` |
| Réseau | `http` (LRCLIB, Deezer, iTunes) |
| Médias | `cached_network_image`, `file_picker`, `path_provider` |
| Métadonnées | `audio_metadata_reader` |
| Desktop | `window_manager` |

## Démarrage

```bash
flutter pub get
flutter run -d linux      # ou -d windows, -d android, -d ios
```

### Linux — moteur audio

La lecture audio nécessite `libmpv`. Sur Debian/Ubuntu :

```bash
sudo apt install libmpv2
```

Sans droits administrateur, le dépôt fournit un script qui récupère `libmpv` et
ses deux dépendances manquantes dans `linux/third_party/libmpv/lib` (dossier
ignoré par git) :

```bash
./tool/fetch_linux_libmpv.sh
./tool/run_linux.sh
```

`tool/run_linux.sh` compile puis lance le bundle avec le `LD_LIBRARY_PATH`
adéquat. `flutter run -d linux` fonctionne également si `libmpv` est installé au
niveau système.

### Android

La permission `INTERNET` est déjà déclarée dans le manifeste principal (paroles,
pochettes et recherche en ligne).

### Windows

Aucune dépendance externe : `media_kit_libs_audio` embarque le moteur.

## Contenus de démonstration

Quatre morceaux libres de droits sont générés localement pour que l'application
soit utilisable immédiatement, sans compte ni clé API :

| Morceau | Artiste |
| --- | --- |
| Nuit Électrique | Klara Vance |
| Horizons Solaires | Léo Moreau |
| Onde Boréale | Solène |
| Écho Cobalt | Yanis K. |

Les fichiers se trouvent dans `assets/audio/`, les pochettes et portraits dans
`assets/images/`.

## Architecture

```
lib/
├── core/            # thème, jetons de design, formateurs
├── data/
│   ├── models/      # Track, SongLyrics, AppSettings
│   ├── repositories/# bibliothèque et préférences persistées
│   └── services/    # audio, paroles, pochettes, métadonnées, catalogue
├── presentation/
│   ├── controllers/ # état (lecture, bibliothèque, réglages)
│   ├── screens/     # lecteur, bibliothèque, découverte, artiste, EQ, réglages
│   ├── shell/       # navigation adaptative mobile/desktop
│   └── widgets/     # composants réutilisables
├── app.dart
└── main.dart
```

Les services réseau sont sans clé API :

- paroles : `https://lrclib.net/api`
- catalogue et pochettes : API publique Deezer + iTunes Search API

## Tests

```bash
flutter test
flutter analyze
```

Les tests couvrent le parsing LRC, la sérialisation des modèles, les formateurs
et les thèmes.

## Design

Les maquettes de référence (HTML exporté du design system) sont conservées dans
`design/maquette/`, avec le document `auralis_design_system.md`.
