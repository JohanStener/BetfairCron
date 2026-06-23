#!/bin/bash
trap 'echo "EXIT:$? LINE:$LINENO CMD:$BASH_COMMAND" >> /tmp/bfexit.log' EXIT

# === KONFIG ===
START_HOUR=7
END_HOUR=23

DIR="$(cd "$(dirname "$0")" && pwd)"
LOG_FILE="$DIR/logs/browserflow.log"
mkdir -p "$DIR/logs"

HOUR=$(date +%-H)
if [ "$HOUR" -lt "$START_HOUR" ] || [ "$HOUR" -ge "$END_HOUR" ]; then
    exit 0
fi

if ! pgrep -x "Google Chrome" > /dev/null 2>&1; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') - SKIP: Chrome kører ikke" >> "$LOG_FILE"
    exit 0
fi

PYTHON="/Library/Frameworks/Python.framework/Versions/3.13/bin/python3"
FIND_SCRIPT="$DIR/find_button.py"
CLICLICK="/opt/homebrew/bin/cliclick"

# Trin 1: Prøv at finde knappen — panel er måske allerede åbent
COORDS=$("$PYTHON" "$FIND_SCRIPT" 2>/dev/null)

# Trin 3: Ikke fundet → aktiver Chrome-vinduet og send Cmd+Shift+B via send_shortcut
if [ -z "$COORDS" ]; then
    /usr/bin/osascript -e '
tell application "Google Chrome"
    set targetWindow to missing value
    repeat with w in windows
        repeat with t in tabs of w
            if URL of t contains "betfair.com" or URL of t contains "rebelbetting.com" then
                set targetWindow to w
                exit repeat
            end if
        end repeat
        if targetWindow is not missing value then exit repeat
    end repeat
    if targetWindow is missing value then return
    set index of targetWindow to 1
    activate
end tell' 2>/dev/null
    sleep 0.5
    "$DIR/send_shortcut"
    sleep 1.5
    COORDS=$("$PYTHON" "$FIND_SCRIPT" 2>/dev/null)
fi

if [ -z "$COORDS" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') - FEJL: Knap ikke fundet" >> "$LOG_FILE"
    exit 1
fi

BTN_X=$(echo "$COORDS" | awk '{print $1}')
BTN_Y=$(echo "$COORDS" | awk '{print $2}')

# Trin 4: Klik på knappen (dobbelt-klik)
"$CLICLICK" c:${BTN_X},${BTN_Y}
sleep 0.4
"$CLICLICK" c:${BTN_X},${BTN_Y}

# Trin 5: Gå tilbage til liste-view i Browserflow
sleep 0.8
"$CLICLICK" kp:esc

echo "$(date '+%Y-%m-%d %H:%M:%S') - Flow triggered ved (${BTN_X},${BTN_Y}) (kl. $(date '+%H:%M'))" >> "$LOG_FILE"
