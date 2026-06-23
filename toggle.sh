#!/bin/bash

LABEL="com.bettingskolen.browserflow"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
UID_NUM=$(id -u)

if ! [ -f "$PLIST" ]; then
    echo "Automation ikke installeret. Kør install.sh først."
    exit 1
fi

if launchctl print gui/$UID_NUM/$LABEL > /dev/null 2>&1; then
    launchctl bootout gui/$UID_NUM "$PLIST"
    echo "⏸  Automation sat på pause"
else
    launchctl bootstrap gui/$UID_NUM "$PLIST"
    echo "▶  Automation genstartet (kører hvert 15. min, 07-23)"
fi
