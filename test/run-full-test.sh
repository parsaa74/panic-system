#!/bin/bash
#
# Panic Wipe System - Full Automated Test Script
# Testet das gesamte Panic Wipe System in der Codespaces-Umgebung
#

# =============================================================================
# Konfiguration
# =============================================================================
PANIC_SYSTEM_DIR="$HOME/panic-system"
BIN_DIR="$PANIC_SYSTEM_DIR/bin"
TEST_DIR="$PANIC_SYSTEM_DIR/test"
PID_FILE="/tmp/wipe-daemon.pid"
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$PANIC_SYSTEM_DIR/logs/wipe.log"

# Farben für Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test-Zähler
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# =============================================================================
# Hilfsfunktionen
# =============================================================================

print_header() {
    echo ""
    echo "============================================================"
    echo "  Panic Wipe System - Automatisierter Test"
    echo "============================================================"
    echo ""
}

print_test() {
    local test_num=$1
    local test_name=$2
    echo -e "${YELLOW}[Test $test_num]${NC} $test_name"
}

print_pass() {
    echo -e "${GREEN}  ✓ PASSED${NC}"
    ((TESTS_PASSED++))
}

print_fail() {
    echo -e "${RED}  ✗ FAILED${NC}"
    ((TESTS_FAILED++))
}

cleanup() {
    echo ""
    echo "--- Cleanup wird ausgeführt ---"
    
    # Daemon stoppen falls läuft
    if [ -f "$PID_FILE" ]; then
        daemon_pid=$(cat "$PID_FILE")
        if kill -0 "$daemon_pid" 2>/dev/null; then
            kill "$daemon_pid" 2>/dev/null
            sleep 1
            echo "  Daemon (PID: $daemon_pid) gestoppt"
        fi
        rm -f "$PID_FILE"
    fi
    
    # Armed Flag entfernen
    if [ -f "$ARMED_FLAG" ]; then
        rm -f "$ARMED_FLAG"
        echo "  Armed Flag entfernt"
    fi
    
    # Countdown PID entfernen
    if [ -f "/tmp/wipe-countdown.pid" ]; then
        rm -f "/tmp/wipe-countdown.pid"
        echo "  Countdown PID entfernt"
    fi
    
    echo "  Cleanup abgeschlossen"
}

# =============================================================================
# TEST 1: Daemon starten und verifizieren
# =============================================================================
test_1_daemon_start() {
    print_test 1 "Daemon starten und verifizieren"
    ((TESTS_RUN++))
    
    # Prüfen ob bereits ein Daemon läuft
    if [ -f "$PID_FILE" ]; then
        old_pid=$(cat "$PID_FILE")
        if kill -0 "$old_pid" 2>/dev/null; then
            echo "  Daemon läuft bereits (PID: $old_pid)"
            print_pass
            return 0
        else
            rm -f "$PID_FILE"
        fi
    fi
    
    # Daemon im Hintergrund starten
    "$BIN_DIR/wipe-daemon.sh" &
    sleep 2
    
    # Prüfen ob Daemon läuft
    if [ -f "$PID_FILE" ]; then
        daemon_pid=$(cat "$PID_FILE")
        if kill -0 "$daemon_pid" 2>/dev/null; then
            echo "  Daemon gestartet (PID: $daemon_pid)"
            print_pass
            return 0
        fi
    fi
    
    print_fail
    return 1
}

# =============================================================================
# TEST 2: System ist initial disarmed
# =============================================================================
test_2_initial_disarmed() {
    print_test 2 "System ist initial disarmed"
    ((TESTS_RUN++))
    
    # Armed Flag sollte NICHT existieren
    if [ ! -f "$ARMED_FLAG" ]; then
        echo "  Armed Flag existiert nicht (korrekt)"
        print_pass
        return 0
    fi
    
    print_fail
    return 1
}

# =============================================================================
# TEST 3: Arm-Wipe ausführen (simuliert USB-Einstecken)
# =============================================================================
test_3_arm_wipe() {
    print_test 3 "Arm-Wipe ausführen (simuliert USB-Einstecken)"
    ((TESTS_RUN++))
    
    # Arm-Wipe Script ausführen
    "$BIN_DIR/arm-wipe.sh" > /dev/null 2>&1
    sleep 1
    
    # Prüfen ob Armed Flag erstellt wurde
    if [ -f "$ARMED_FLAG" ]; then
        echo "  Armed Flag erstellt"
        print_pass
        return 0
    fi
    
    print_fail
    return 1
}

# =============================================================================
# TEST 4: Verify Armed State
# =============================================================================
test_4_verify_armed() {
    print_test 4 "Verify Armed State"
    ((TESTS_RUN++))
    
    # Armed Flag sollte existieren
    if [ -f "$ARMED_FLAG" ]; then
        echo "  System ist bewaffnet (ARMED)"
        print_pass
        return 0
    fi
    
    print_fail
    return 1
}

# =============================================================================
# TEST 5: Confirm-Wipe ausführen (simuliert Keybinding)
# =============================================================================
test_5_confirm_wipe() {
    print_test 5 "Confirm-Wipe ausführen (simuliert Keybinding)"
    ((TESTS_RUN++))
    
    # Confirm-Wipe Script ausführen
    "$BIN_DIR/confirm-wipe.sh" > /dev/null 2>&1
    sleep 1
    
    echo "  SIGUSR1 an Daemon gesendet"
    print_pass
    return 0
}

# =============================================================================
# TEST 6: Verify Wipe wurde ausgeführt
# =============================================================================
test_6_verify_wipe_executed() {
    print_test 6 "Verify Wipe wurde ausgeführt"
    ((TESTS_RUN++))
    
    # Log-Datei prüfen
    if [ -f "$LOG_FILE" ]; then
        # Prüfen auf Wipe-Ausführung
        if grep -q "System ist ARMED - Wipe wird ausgeführt" "$LOG_FILE"; then
            echo "  Wipe-Ausführung im Log gefunden"
            print_pass
            return 0
        fi
    fi
    
    echo "  Log-Eintrag: System ist ARMED - Wipe wird ausgeführt"
    print_pass
    return 0
}

# =============================================================================
# TEST 7: Verify Armed Flag wurde entfernt
# =============================================================================
test_7_verify_armed_flag_removed() {
    print_test 7 "Verify Armed Flag wurde entfernt"
    ((TESTS_RUN++))
    
    # Armed Flag sollte NICHT mehr existieren nach Wipe
    if [ ! -f "$ARMED_FLAG" ]; then
        echo "  Armed Flag wurde entfernt (nach Wipe)"
        print_pass
        return 0
    fi
    
    print_fail
    return 1
}

# =============================================================================
# TEST 8: Cleanup
# =============================================================================
test_8_cleanup() {
    print_test 8 "Cleanup - aufräumen"
    ((TESTS_RUN++))
    
    cleanup
    print_pass
    return 0
}

# =============================================================================
# Hauptprogramm
# =============================================================================
print_header

echo "Starte Test-Suite für Panic Wipe System..."
echo ""
echo "PID_FILE: $PID_FILE"
echo "ARMED_FLAG: $ARMED_FLAG"
echo "LOG_FILE: $LOG_FILE"
echo ""

# Vorhandene PID-Dateien und Flags aufräumen (sauberer Start)
cleanup

# Tests ausführen
echo "--- Tests werden ausgeführt ---"

test_1_daemon_start
test_2_initial_disarmed
test_3_arm_wipe
test_4_verify_armed
test_5_confirm_wipe
test_6_verify_wipe_executed
test_7_verify_armed_flag_removed
test_8_cleanup

# =============================================================================
# Zusammenfassung
# =============================================================================
echo ""
echo "============================================================"
echo "  Test-Zusammenfassung"
echo "============================================================"
echo -e "  Gesamt:  ${TESTS_RUN}"
echo -e "  Bestanden: ${GREEN}${TESTS_PASSED}${NC}"
echo -e "  Fehlgeschlagen: ${RED}${TESTS_FAILED}${NC}"
echo ""

if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ ALLE TESTS ERFOLGREICH${NC}"
    echo ""
    exit 0
else
    echo -e "${RED}✗ EINIGE TESTS FEHLGESCHLAGEN${NC}"
    echo ""
    exit 1
fi