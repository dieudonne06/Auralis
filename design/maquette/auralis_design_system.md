---
name: "Auralis"
description: "Système de design moderne et tactile pour lecteur de musique multiplateforme (Mobile & Desktop) avec visualiseur audio animé et thèmes dynamiques."
---

## Overview

**Auralis** est un lecteur de musique hybride (fichiers locaux haute résolution et streaming) pensé pour les audiophiles exigeants qui veulent ressentir le rythme visuellement, à la manière de Muso Player. L'interface privilégie une scène centrale immersive autour de la pochette d'album et d'un visualiseur audio réactif en temps réel, entourée de contrôles tactiles précis et d'un sélecteur de thèmes instantané.

Le style mêle **Minimalisme Studio** et **Surfaces Tactiles** : des couches tonales sombres (ou claires selon le mode choisi) sans ombres lourdes, des bordures fines à faible contraste, et des accents saturés qui pulsent au rythme de la musique.

## Colors

La palette s'appuie sur un bleu cobalt électrique (**Cobalt Noir**) comme couleur primaire par défaut sur des surfaces noir obsidienne profondes, accompagné d'un tertiaire ambre pour les indicateurs audio haute résolution (FLAC / Hi-Res). Des jetons de thèmes additionnels (`amber`, `emerald`, `cobalt`) permettent à l'utilisateur de basculer d'ambiance sonore directement depuis le lecteur.

- **Primary :** Actions principales de lecture (Play/Pause), barre de progression active, onglet sélectionné.
- **Secondary :** Contrôles secondaires, états actifs de répétition/aléatoire, badges de thème.
- **Tertiary :** Indicateurs de qualité audio lossless, synchronisation des paroles.
- **Surface & Containers :** Hiérarchie tonale noir obsidienne en couches (`surface-container-lowest` à `surface-container-highest`) pour séparer la navigation, la scène du lecteur et les panneaux latéraux sans surcharge visuelle.

```yaml
colors:
  accent: "#2563EB"
  theme-amber: "#E86F2C"
  theme-emerald: "#10B981"
  theme-cobalt: "#2563EB"
  light:
    primary: "#004AC6"
    on-primary: "#FFFFFF"
    primary-container: "#2563EB"
    on-primary-container: "#EEEFFF"
    secondary: "#495C95"
    on-secondary: "#FFFFFF"
    secondary-container: "#ACBFFF"
    on-secondary-container: "#394C84"
    tertiary: "#943700"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#BC4800"
    on-tertiary-container: "#FFEDE6"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#FAF8FF"
    on-background: "#191B23"
    surface: "#FAF8FF"
    surface-dim: "#D9D9E5"
    surface-bright: "#FAF8FF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F3F3FE"
    surface-container: "#EDEDF9"
    surface-container-high: "#E7E7F3"
    surface-container-highest: "#E1E2ED"
    on-surface: "#191B23"
    surface-variant: "#DFE1F4"
    on-surface-variant: "#434655"
    outline: "#737686"
    outline-variant: "#C3C6D7"
    inverse-surface: "#2E3039"
    inverse-on-surface: "#F0F0FB"
    inverse-primary: "#B4C5FF"
  dark:
    primary: "#B4C5FF"
    on-primary: "#002A78"
    primary-container: "#2563EB"
    on-primary-container: "#EEEFFF"
    secondary: "#B4C5FF"
    on-secondary: "#182D63"
    secondary-container: "#33467E"
    on-secondary-container: "#A4B6F5"
    tertiary: "#FFB596"
    on-tertiary: "#581E00"
    tertiary-container: "#BC4800"
    on-tertiary-container: "#FFEDE6"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#11131B"
    on-background: "#E1E2ED"
    surface: "#11131B"
    surface-dim: "#11131B"
    surface-bright: "#373942"
    surface-container-lowest: "#0C0E16"
    surface-container-low: "#191B23"
    surface-container: "#1D1F27"
    surface-container-high: "#282A32"
    surface-container-highest: "#32343D"
    on-surface: "#E1E2ED"
    surface-variant: "#434655"
    on-surface-variant: "#C3C6D7"
    outline: "#8D90A0"
    outline-variant: "#434655"
    inverse-surface: "#E1E2ED"
    inverse-on-surface: "#2E3039"
    inverse-primary: "#0053DB"
```

## Typography

L'association typographique réunit **Space Grotesk** pour les titres expressifs (noms de morceaux, en-têtes), **Geist** pour la lisibilité de l'interface et des paroles, et **Space Mono** pour les compteurs temporels, fréquences d'égaliseur (Hz/dB) et débits binaires (kbps / kHz). Tous les chiffres utilisent `tabular-nums`.

```yaml
typography:
  display-lg:
    fontFamily: "Space Grotesk"
    fontSize: 40px
    fontWeight: 700
    lineHeight: 46px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Space Grotesk"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Space Grotesk"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Space Grotesk"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: 0px
  title-lg:
    fontFamily: "Space Grotesk"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Geist"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Geist"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Geist"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Geist"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Geist"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  mono-md:
    fontFamily: "Space Mono"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Space Mono"
    fontSize: 11px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.2px
```

## Layout & Spacing

L'architecture suit un modèle **Studio Split** :
- **Desktop (`>= 1024px`)** : Grille fluide en 3 zones — barre latérale gauche compacte (navigation Bibliothèque, Découvrir, Fichiers locaux, Thèmes), scène centrale généreuse (pochette animée, visualiseur audio, contrôles de lecture), et panneau latéral droit à onglets (Paroles synchronisées, Égaliseur 5 bandes, File d'attente).
- **Mobile (`390px`)** : Lecteur plein écran épuré centré sur la pochette et le visualiseur, contrôles ergonomiques accessibles au pouce, et barre d'onglets inférieure permettant de basculer vers Paroles, Égaliseur ou Bibliothèque.

Une échelle d'espacement stricte basée sur `4px` / `8px` assure l'alignement vertical et horizontal.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 24px
  gutter-xl: 32px
  section: 48px
  page-margin: 24px
```

## Elevation & Depth

La hiérarchie visuelle repose sur des **couches tonales** (`surface-container-low` → `surface-container` → `surface-container-high`) et des **contours subtils** (`outline-variant` à faible opacité). Aucune ombre portée lourde n'est utilisée, afin de préserver la netteté des visualiseurs lumineux et des pochettes d'albums.

## Shapes

Langage **Soft Tactile** : des angles généreux (`16px` à `24px`) pour les pochettes d'albums, les panneaux et les cartes, associés à des boutons pilules (`9999px`) pour les contrôles de lecture et les puces de filtres/thèmes.

```yaml
rounded:
  sm: 6px
  DEFAULT: 12px
  md: 16px
  lg: 20px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Le mouvement est au cœur de l'expérience d'écoute :
- **Visualiseur audio en direct** : Les barres spectrales et l'anneau d'onde réagissent en continu lorsque la lecture est active (`Play`), et s'apaisent en douceur lors de la mise en pause (`Pause`).
- **Rotation / Respiration de pochette** : Subtile mise en valeur de la pochette pendant la lecture, respectant `prefers-reduced-motion`.
- **Transitions de thèmes et d'onglets** : Rapides et fluides (`150ms`–`250ms`), uniquement sur `transform`, `opacity` et couleurs.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
  beat-pulse:
    duration: 600ms
    delay: 0ms
    timingFunction: ease-in-out
```

## Voice & Content Strategy

- **Ton** : Direct, chaleureux, orienté musique et précision audio, entièrement en français.
- **Casse** : Casse de phrase (*Sentence case*) pour les titres de sections, boutons et libellés.
- **Terminologie** : « Morceau », « File d'attente », « Paroles », « Égaliseur », « Thème », « Hors ligne ».
- **Formats numériques** : Durées au format `MM:SS` (`03:42`), fréquences en `Hz` / `kHz`, gains en `+3.5 dB` avec `tabular-nums`.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Slider** → `@components/slider.html` — `slider-continuous`, `slider-discrete`, `slider-range`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
