# Paladin Tank (Schutz-Helfer) – Changelog

## 0.1.4 (27.12.2026)
- **Behoben: Fehlermeldung beim Laden.** Das Addon wollte das Kampflog mitlesen, das WoW Forever für Addons sperrt. Diese Abfrage ist entfernt.
- Der Modus „Auto“ zählt Gegner über die Namensplaketten. Schalte die gegnerischen Namensplaketten dafür ein.

## 0.1.3 (20.12.2026)
- **Behoben: Kampflog fehlte.** Beim Start wollte das Addon ein Ereignis anmelden, das WoW Forever nicht mehr kennt. Dabei brach die Anmeldung ab. Jetzt wird jedes Ereignis einzeln angemeldet.
- **Zusammenspiel mit Paladin Seals (Siegel-Helfer):** Der Schutz-Helfer nutzt die Siegeldauer, die der Siegel-Helfer gelernt hat (statt fest 30 Sek.), und beide teilen die gelernte Abklingzeit von Richturteil.
- **„Kein Siegel“ nur noch einmal:** Läuft der Siegel-Helfer mit eingeschalteter Warnung, warnt der Schutz-Helfer nicht mehr zusätzlich.
- Gemeinsame Spracheinstellung, wenn der Schutz-Helfer in Paladin Forge läuft.

## 0.1.1 (13.12.2026)
- **Behoben: Richturteil blieb oben stehen.** Im Kampf gibt WoW Forever die Abklingzeit von Richturteil nicht lesbar heraus, das Addon hat es deshalb als „bereit“ gewertet. Jetzt zählt der Schutz-Helfer die Abklingzeit selbst ab dem Moment, in dem du wirkst, und Weihe, Heiliger Schild usw. rücken sofort nach.

## 0.1.0 (11.12.2026)
Erste Version:
- Rotationsanzeige: ein großes Symbol für die nächste Fähigkeit, daneben die zwei danach, nach der Prioliste aus dem Schutz-Paladin-Guide.
- Modus Auto, 1 Ziel oder AoE: per Knopf, Taste oder `/schutz modus`. Auto schaltet ab 2 Gegnern auf AoE um.
- Cooldown-Leiste (Bollwerk des Templers, Gottesschild, Handauflegung, Segen des Schutzes, Schnelles Richturteil), rot solange Vorahnung läuft.
- Warnungen bei fehlendem Zorn der Gerechtigkeit, Siegel oder Aura und bei wenig Mana.
- Deutsch und Englisch (automatisch oder fest), Logo in der Addon-Liste.
