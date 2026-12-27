# Paladin Tank (Schutz-Helfer) – Rotationshilfe für Schutz-Paladine in WoW: Forever

[![Discord](https://img.shields.io/badge/Discord-Forever--Addons-5865F2?logo=discord&logoColor=white)](https://discord.gg/uEaAeNwx8R)

> 💬 **Hilfe, Bugs & Ideen:** Komm auf unseren Discord-Server **[Forever-Addons](https://discord.gg/uEaAeNwx8R)**.

Zeigt dir im Kampf, welche Fähigkeit als Nächstes dran ist – für Einzelziel und AoE. Im Spiel heißt das Addon **Schutz-Helfer** (englischer Client: *Paladin Tank*).

---

## Funktionen

- **Rotationsanzeige:** großes Symbol für die nächste Fähigkeit, daneben die zwei danach – nach der Prioliste aus unserem Schutz-Paladin-Guide
- **Einzelziel / AoE / Auto:** umschalten per Knopf, Taste oder Befehl; Auto wechselt ab 2 Gegnern auf AoE (dafür die gegnerischen Namensplaketten einschalten)
- **Cooldown-Leiste:** Bollwerk des Templers, Gottesschild, Handauflegung, Segen des Schutzes, Schnelles Richturteil – rot, solange *Vorahnung* läuft
- **Warnungen** in der Bildschirmmitte bei fehlendem Zorn der Gerechtigkeit, Siegel oder Aura und bei wenig Mana
- **Eigene Abklingzeit-Zählung** für Zauber, deren Abklingzeit WoW Forever im Kampf verbirgt
- **Tastenbelegung** für Moduswechsel (Esc → Tastaturbelegung → Schutz-Helfer)
- **Deutsch und Englisch** – automatisch nach Spielsprache oder fest einstellbar

## Installation

1. Den Ordner **`SchutzHelfer`** aus diesem Repository (oder aus der Zip-Datei unter *Releases*) nach
   `World of Warcraft\_forever_\Interface\AddOns\` kopieren.
   Wichtig: Der Ordner muss genau `SchutzHelfer` heißen – also nicht den ganzen Repository-Ordner kopieren.
2. In der Charakterauswahl unter **AddOns** „Schutz-Helfer“ aktivieren.
3. Mit einem Paladin einloggen, `/schutz test` eingeben und die Anzeige an die gewünschte Stelle ziehen.

## Befehle

| Befehl | Wirkung |
|---|---|
| `/schutz` | Menü öffnen (englisch `/prottank`) |
| `/schutz test` | Vorschau der Anzeige |
| `/schutz modus auto` / `ziel` / `aoe` | Modus wählen (`mode auto/single/aoe`) |
| `/schutz status` | Zeigt, welche Zauber erkannt werden |
| `/schutz sperren` / `entsperren` | Anzeige festmachen / verschiebbar machen (`lock` / `unlock`) |
| `/schutz sprache auto` / `de` / `en` | Sprache wählen (`language`) |
| `/schutz guide` | Öffnet den Paladin Tank Guide, falls installiert |
| `/schutz reset` | Position zurücksetzen |
| `/schutz hilfe` | Alle Befehle im Chat (`help`) |

## Häufige Fragen

**Ein Zauber wird bei `/schutz status` rot angezeigt.**
Dann stimmt sein Name in WoW Forever nicht ganz oder du hast ihn noch nicht gelernt. Bitte mit Screenshot auf unserem [Discord](https://discord.gg/uEaAeNwx8R) melden.

**Passt gut dazu:** [Paladin Tank Guide](https://github.com/Goromier/PaladinTankGuide) – der komplette Schutz-Paladin-Guide als Fenster im Spiel.

---

## English

Rotation helper for Protection Paladins in WoW: Forever: shows the next ability (plus the two after it) for single target and AoE, switches mode manually or automatically, cooldown bar with Forbearance warning and warnings for missing Righteous Fury, seal, aura or low mana. Type `/prottank` in game. Copy the **`SchutzHelfer`** folder into `Interface\AddOns`. Help, bugs & ideas: **[Discord](https://discord.gg/uEaAeNwx8R)**.

## Projekt

| Datei | Inhalt |
|---|---|
| `SchutzHelfer/SchutzHelfer.toc` | Addon-Beschreibung für WoW |
| `SchutzHelfer/SchutzHelfer.lua` | Rotationsanzeige, Cooldowns, Warnungen, Menü, Befehle |
| `SchutzHelfer/Bindings.xml` | Tastenbelegungen |
| `SchutzHelfer/Logo.tga` | Logo für die Addon-Liste |
| `CHANGELOG.md` | Änderungen je Version |

Autor: Goromier · Lizenz: MIT (siehe `LICENSE`)

Weitere Addons von uns: [Paladin Tank Guide](https://github.com/Goromier/PaladinTankGuide) · [Paladin Healer](https://github.com/Goromier/PaladinHealer) · [Paladin Seals](https://github.com/Goromier/PaladinSeals) · [Paladin Debuffer](https://github.com/Goromier/PaladinDebuffer) · [BeuteBuch](https://github.com/Goromier/BeuteBuch)
