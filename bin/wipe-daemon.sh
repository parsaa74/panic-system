#!/bin/bash
#
# Wipe Daemon - Panic Wipe System
# Wartet auf SIGUSR1 Signal und führt den Wipe aus
#

# ============================================
# Konfiguration
# ============================================
PID_FILE="/tmp/wipe-daemon.pid"
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="/home/codespace/panic-system/logs/wipe.log"
WIPE_SCRIPT="/home/codespace/panic-system/bin/wipe-execute.sh"

# ============================================
# Logging-Funktion mit Zeitstempel
# ============================================
log() {
    local message="$1"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $message" >> "$LOG_FILE"
}

# ============================================
# Cleanup-Funktion beim Beenden
# ============================================
cleanup() {
    log "Wipe Daemon wird beendet (PID: $$)"
    
    # PID-Datei entfernen
    if [ -f "$PID_FILE" ]; then
        rm -f "$PID_FILE"
    fi
    
    exit 0
}

# ============================================
# execute_wipe() - Wipe ausführen
# ============================================
execute_wipe() {
    log "SIGUSR1 Signal empfangen - Wipe wird geprüft..."
    
    # Prüfen ob das System armed ist
    if [ ! -f "$ARMED_FLAG" ]; then
        log "WIPE ABGEBROCHEN: System ist nicht armed (ARMED_FLAG nicht gesetzt)"
        log "Um den Wipe zu aktivieren, führen Sie arm-wipe.sh aus"
        return
    fi
    
    log "System ist ARMED - Wipe wird ausgeführt..."
    
    # Wipe-Skript ausführen
    if [ -x "$WIPE_SCRIPT" ]; then
        "$WIPE_SCRIPT"
        local exit_code=$?
        
        if [ $exit_code -eq 0 ]; then
            log "Wipe erfolgreich abgeschlossen"
        else
            log "Wipe fehlgeschlagen mit Exit-Code: $exit_code"
        fi
    else
        log "FEHLER: Wipe-Skript nicht gefunden oder nicht ausführbar: $WIPE_SCRIPT"
    fi
}

# ============================================
# Signal-Trap Konfiguration
# ============================================
# SIGUSR1 führt execute_wipe aus
trap 'execute_wipe' USR1

# TERM und INT führen cleanup aus
trap 'cleanup' TERM INT

# ============================================
# Hauptprogramm
# ============================================

# Prüfen ob bereits ein Daemon läuft
if [ -f "$PID_FILE" ]; then
    old_pid=$(cat "$PID_FILE")
    if kill -0 "$old_pid" 2>/dev/null; then
        echo "FEHLER: Wipe Daemon läuft bereits (PID: $old_pid)"
        exit 1
    else
        # Veraltete PID-Datei entfernen
        rm -f "$PID_FILE"
    fi
fi

# PID-Datei schreiben
echo $$ > "$PID_FILE"

log "Wipe Daemon gestartet (PID: $$)"
log "Warte auf SIGUSR1 Signal für Wipe-Ausführung..."
log "ARMED_FLAG: $ARMED_FLAG"
log "WIPE_SCRIPT: $WIPE_SCRIPT"

# ============================================
# Main Loop
# ============================================
# Der sleep/wait Pattern ist kritisch für Signal-Verarbeitung in bash
while true; do
    sleep 5 &
    wait $!
done
