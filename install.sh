#!/bin/bash
set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

DIR="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/Library/Application Support/BetfairCron"
LABEL="com.bettingskolen.browserflow"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
UID_NUM=$(id -u)

echo ""
echo "=== BetfairCron — Installation ==="
echo ""

# 1. Check macOS
if [[ "$(uname)" != "Darwin" ]]; then
    echo -e "${RED}✗ Kræver macOS${NC}"
    exit 1
fi

# 2. Check Homebrew
if ! command -v brew &>/dev/null; then
    echo -e "${RED}✗ Homebrew er ikke installeret.${NC}"
    echo "  Installér det fra https://brew.sh og kør install.sh igen."
    exit 1
fi

# 3. Check/installer cliclick
if ! command -v cliclick &>/dev/null; then
    echo "→ Installerer cliclick..."
    brew install cliclick
fi
echo -e "${GREEN}✓ cliclick${NC}"

# 4. Find Python 3
PYTHON=""
for candidate in python3 python3.13 python3.12 python3.11; do
    if command -v "$candidate" &>/dev/null; then
        PYTHON="$(command -v "$candidate")"
        break
    fi
done
if [ -z "$PYTHON" ]; then
    echo -e "${RED}✗ Python 3 ikke fundet.${NC}"
    echo "  Installér fra https://www.python.org/downloads/ og kør install.sh igen."
    exit 1
fi
echo -e "${GREEN}✓ Python: $PYTHON${NC}"

# 5. Check/installer Python-pakker
if ! "$PYTHON" -c "import cv2, numpy" 2>/dev/null; then
    echo "→ Installerer Python-pakker (opencv-python, numpy, pyobjc-framework-Quartz)..."
    "$PYTHON" -m pip install --quiet opencv-python numpy pyobjc-framework-Quartz
fi
echo -e "${GREEN}✓ Python-pakker (cv2, numpy, Quartz)${NC}"

# 6. Kopier filer
echo "→ Kopierer filer til ~/Library/Application Support/BetfairCron/..."
mkdir -p "$DEST/logs"
mkdir -p "$DEST/assets"
cp "$DIR/run_browserflow.sh" "$DEST/"
cp "$DIR/find_button.py" "$DEST/"
cp "$DIR/toggle.sh" "$DEST/"
cp "$DIR/assets/play_button.png" "$DEST/assets/"
cp "$DIR/assets/play_button_detail.png" "$DEST/assets/"
chmod +x "$DEST/run_browserflow.sh" "$DEST/toggle.sh"
echo -e "${GREEN}✓ Filer kopieret${NC}"

# 7. Patch Python-sti i run_browserflow.sh
sed -i '' "s|^PYTHON=.*|PYTHON=\"$PYTHON\"|" "$DEST/run_browserflow.sh"
echo -e "${GREEN}✓ Python-sti sat til $PYTHON${NC}"

# 8. Generer plist med korrekte stier
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$DEST/run_browserflow.sh</string>
    </array>
    <key>StartInterval</key>
    <integer>300</integer>
    <key>RunAtLoad</key>
    <false/>
    <key>StandardOutPath</key>
    <string>$DEST/logs/browserflow.log</string>
    <key>StandardErrorPath</key>
    <string>$DEST/logs/browserflow_error.log</string>
</dict>
</plist>
EOF
echo -e "${GREEN}✓ LaunchAgent plist oprettet${NC}"

# 9. Bootstrap launchd
launchctl bootout gui/$UID_NUM "$PLIST" 2>/dev/null || true
launchctl bootstrap gui/$UID_NUM "$PLIST"
echo -e "${GREEN}✓ Automation aktiveret (kører hvert 5. min, 24/7)${NC}"

# 10. Manuelle trin
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${YELLOW}VIGTIGT — 2 manuelle trin inden automationen virker:${NC}"
echo ""
echo "  1. Accessibility-tilladelse til osascript:"
echo "     System Settings → Privacy & Security → Accessibility"
echo "     Klik '+' → Gå til /usr/bin/ → Vælg 'osascript'"
echo ""
echo "  2. Sæt Browserflow-genvej til Option+J:"
echo "     Åbn chrome://extensions/shortcuts i Chrome"
echo "     Find Browserflow → 'Activate the extension' → sæt til Option+J"
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Test når de 2 trin er gjort:"
echo "  bash \"$DEST/run_browserflow.sh\""
echo ""
echo "Se log:"
echo "  tail -f \"$DEST/logs/browserflow.log\""
echo ""
echo "Pause/genstart:"
echo "  bash \"$DEST/toggle.sh\""
echo ""
