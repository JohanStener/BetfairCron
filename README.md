# BetfairCron — Browserflow Auto-Play

Automatiserer klik på play-knappen i [Browserflow](https://browserflow.app/) hvert 5. minut, 24/7, via macOS launchd.

**Brug case:** Holder et Browserflow-flow kørende automatisk på betfair.com eller rebelbetting.com uden manuel indgriben.

---

## Krav

- macOS 13 Ventura eller nyere (testet på macOS 26 Tahoe)
- [Google Chrome](https://www.google.com/chrome/) med [Browserflow extension](https://chromewebstore.google.com/detail/browserflow/jpnefegldklancelojlhecljinhbagan)
- [Homebrew](https://brew.sh)
- Python 3.11 eller nyere

---

## Installation

**Trin 1 — Klon repo og kør install-script:**

```bash
git clone <repo-url>
cd BetfairCron
bash install.sh
```

Install-scriptet gør automatisk:
- Installerer `cliclick` (Homebrew)
- Installerer Python-pakker: `opencv-python`, `numpy`, `pyobjc-framework-Quartz`
- Kopierer scripts til `~/Library/Application Support/BetfairCron/`
- Registrerer og aktiverer LaunchAgent (kører hvert 5. min, 24/7)

**Trin 2 — 2 manuelle trin (kan ikke automatiseres):**

**A) Accessibility-tilladelse til osascript:**
1. Åbn System Settings → Privacy & Security → Accessibility
2. Klik `+`
3. Tryk `Cmd+Shift+G`, skriv `/usr/bin/` og vælg `osascript`

**B) Sæt Browserflow-genvej til Option+J:**
1. Åbn `chrome://extensions/shortcuts` i Chrome
2. Find Browserflow → "Activate the extension"
3. Sæt genvejen til `Option+J`

---

## Test

Sørg for at Chrome er åben med betfair.com eller rebelbetting.com, og kør:

```bash
bash ~/Library/Application\ Support/BetfairCron/run_browserflow.sh
echo "Exit: $?"
```

Exit 0 = succes. Se logfilen for detaljer:

```bash
tail -f ~/Library/Application\ Support/BetfairCron/logs/browserflow.log
```

---

## Pause / genstart

```bash
bash ~/Library/Application\ Support/BetfairCron/toggle.sh
```

---

## Templates (avanceret)

Automationen finder play-knappen via skærmbillede-matching (OpenCV). De medfølgende templates (`assets/play_button.png`, `assets/play_button_detail.png`) er lavet fra en MacBook Retina-skærm.

Multi-scale matching (0.5x–2.0x) håndterer automatisk forskellen mellem Retina og ekstern monitor. Hvis Browserflow hos dig har et andet tema eller UI-version og knappen ikke genkendes, skal du lave nye templates:

1. Åbn Browserflow-panelet i Chrome (Option+J)
2. Tag et screenshot: `screencapture -x /tmp/screen.png`
3. Crop et udsnit af play-knappen og gem som `assets/play_button.png`
4. Kør `bash install.sh` igen for at kopiere de nye templates

Debug-log med confidence-værdier:
```bash
tail -f ~/Library/Application\ Support/BetfairCron/logs/find_button_debug.log
```

---

## Fejlfinding

**Tjek status:**
```bash
launchctl print gui/$(id -u)/com.bettingskolen.browserflow
```

**Logfiler:**
```
~/Library/Application Support/BetfairCron/logs/browserflow.log
~/Library/Application Support/BetfairCron/logs/find_button_debug.log
~/Library/Application Support/BetfairCron/logs/browserflow_error.log
```

**Exit code 78 (permanent deaktivering):**
Hvis launchd viser `last exit code = 78`, er jobbet permanent deaktiveret.
Fix:
```bash
LABEL="com.bettingskolen.browserflow"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
launchctl disable gui/$(id -u)/$LABEL
launchctl enable gui/$(id -u)/$LABEL
launchctl bootstrap gui/$(id -u) "$PLIST"
```

**Chrome tabs:**
Scriptet leder efter betfair.com eller rebelbetting.com i åbne Chrome-tabs. Mindst én af disse skal være åben.

**osascript mangler Accessibility:**
Hvis Option+J ikke sender genvejen, er `/usr/bin/osascript` ikke tilføjet under Accessibility (se trin 2A ovenfor).
