---
name: rasendaten-update
description: Aktualisiert die Rasendaten-Wettbewerbe (neue Resultate, Spielberichte, Vorbereitungsspiele), baut das Dashboard neu und veröffentlicht es. Verwenden, wenn nach einem Spielwochenende neue Spiele erfasst sind oder wenn der Stand der Seite geprüft werden soll.
---

# Rasendaten aktualisieren

Holt neue und geänderte Spiele aller Wettbewerbe aus `config/targets.json`,
rechnet das Dashboard neu und pusht es. GitHub Pages veröffentlicht dann
automatisch.

## Vorbedingungen prüfen

1. Arbeitsverzeichnis ist `C:\Users\sebas\projekte\sfv-dashboard`.
2. **Kein zweiter Zugriff auf den Automations-Chrome.** Während des Updates
   keine Playwright-Skripte, keine Screenshots, kein `connectOverCDP`. Ein
   paralleler Zugriff reisst dem Collector die Verbindung weg, und er bleibt
   stumm hängen. Erst testen, wenn der Lauf fertig ist.
3. `git status` sollte sauber sein. Falls nicht: erst klären, nicht überschreiben.

## Ablauf

```bash
node src/cli.js update > data/update.log 2>&1
```

Der Lauf dauert je nach Spielwochenende 10–30 Minuten. Im Hintergrund starten
und den Fortschritt über `data/update.log` verfolgen — nicht über wiederholtes
Pollen des Chrome.

Was `update` tut: Spielplan, Rangliste und Torschützenliste jedes Wettbewerbs
werden neu gelesen; ein Spielbericht nur dann, wenn das Spiel neu gespielt
wurde, sich das Resultat geändert hat oder beim letzten Mal die Aufstellung
fehlte. Bei Wettbewerben mit `scouting` kommen die Team-Spielpläne dazu.

Danach:

```bash
node src/cli.js build     # data/raw -> web/data, inkl. Verzeichnisse
node src/cli.js bundle    # optional: dist/rasendaten.html
```

## Ergebnis prüfen

- `web/data/index.json`: Anzahl Wettbewerbe und `builtAt` plausibel?
- Im Log nach `!` suchen — fehlgeschlagene Telegramme. Einzelne HTTP 500 sind
  normal (Berichte, die es noch nicht gibt); häufen sie sich, war die Sperre
  aktiv und der Lauf sollte wiederholt werden.
- Der Abgleich in *Daten & Qualität* muss weiterhin aufgehen: die berechnete
  Tabelle stimmt mit der offiziellen Rangliste überein.

## Veröffentlichen

Nur committen, wenn sich tatsächlich etwas geändert hat:

```bash
git add -A && git commit -m "Spieldaten aktualisiert: <kurz was neu ist>"
git push origin main
```

Danach den Deploy abwarten und live gegenprüfen:

```bash
gh run list --limit 1 --json databaseId -q '.[0].databaseId' | xargs -I{} gh run watch {} --exit-status
curl -s https://sebastiankoukoui.github.io/rasendaten/data/index.json
```

## Dem Benutzer berichten

Kurz und konkret: wie viele neue Spiele, welche Wettbewerbe betroffen, ob der
Abgleich mit der offiziellen Rangliste weiterhin stimmt, und was auffiel
(Forfaits, Nullwertungen, fehlende Berichte).

## Hintergrund

Der Matchcenter des SFV blockt automatisierte Zugriffe. Der Collector fährt
deshalb einen normal gestarteten Chrome fern, gedrosselt auf eine Seite pro
1,5 Sekunden. Für den regelmässigen Bezug ist eine Freigabe des SFV nötig —
siehe Abschnitt 1 der README.
