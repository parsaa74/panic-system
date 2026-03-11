#!/bin/bash
#
# Keybinding Confirmation Script für das Panic Wipe System
# Wird durch xbindkeys aufgerufen, wenn der Keybinding gedrückt wird
#

# Konfiguration
ARMED_FLAG="/tmp/wipe-armed"
PID_FILE="/tmp/wipe-daemon.pid"
LOG_FILE="$HOME/panic-system/logs/wipe.log"

# Logging-Funktion mit Zeitstempel
log_message() {
    local message="$1"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $message" >> "$LOG_FILE"
}

# KRITISCHE SICHERHEITSEIGENSCHAFT:
# Wenn Armed Flag NICHT existiert: silent exit (keine Ausgabe, kein Log)
# Dies stellt sicher, dass bei nicht eingestecktem USB das Keybinding unsichtbar ist
if [[ ! -f "$ARMED_FLAG" ]]; then
    exit 0
fi

# Armed Flag existiert - Wipe bestätigen
log_message "Keybinding pressed — Wipe confirmed"

# Prüfen ob PID-Datei existiert und Daemon läuft
if [[ -f "$PID_FILE" ]]; then
    DAEMON_PID=$(cat "$PID_FILE")
    
    # Prüfen ob der Prozess tatsächlich läuft
    if kill -0 "$DAEMON_PID" 2>/dev/null; then
        # SIGUSR1 an den Daemon senden
        kill -SIGUSR1 "$DAEMON_PID"
        log_message "Wipe signal sent to daemon (PID: $DAEMON_PID)"
    else
        log_message "ERROR: Daemon process not running (PID: $DAEMON_PID)"
    fi
else
    log_message "ERROR: PID file not found at $PID_FILE"
fi
