#!/bin/bash
#
# USB Arming Script for Panic Wipe System
# This script is triggered when a specific USB stick is inserted
# It creates the armed flag and optionally starts an auto-wipe countdown
#

# =============================================================================
# Configuration
# =============================================================================

ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="/tmp/wipe.log"
PID_FILE="/tmp/wipe-daemon.pid"
AUTO_WIPE_TIMEOUT=30  # seconds, set to 0 to disable

# =============================================================================
# Functions
# =============================================================================

# Logging function with timestamp
log_message() {
    local level="$1"
    local message="$2"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" | tee -a "$LOG_FILE"
}

# Kill any existing auto-wipe countdown background process
kill_existing_countdown() {
    local countdown_pid_file="/tmp/wipe-countdown.pid"
    if [[ -f "$countdown_pid_file" ]]; then
        local old_pid
        old_pid=$(cat "$countdown_pid_file")
        if [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null; then
            kill "$old_pid" 2>/dev/null
            log_message "INFO" "Killed existing countdown process (PID: $old_pid)"
        fi
        rm -f "$countdown_pid_file"
    fi
}

# Start auto-wipe countdown in background
start_auto_wipe_countdown() {
    if [[ "$AUTO_WIPE_TIMEOUT" -le 0 ]]; then
        log_message "INFO" "Auto-wipe countdown is disabled (timeout=0)"
        return
    fi

    local countdown_pid=$$
    echo "$countdown_pid" > /tmp/wipe-countdown.pid
    
    (
        sleep "$AUTO_WIPE_TIMEOUT"
        
        # Check if system is still armed after timeout
        if [[ -f "$ARMED_FLAG" ]]; then
            log_message "WARN" "Auto-wipe timeout reached - system is still ARMED"
            
            # Check if daemon is running and send SIGUSR1
            if [[ -f "$PID_FILE" ]]; then
                local daemon_pid
                daemon_pid=$(cat "$PID_FILE")
                if [[ -n "$daemon_pid" ]] && kill -0 "$daemon_pid" 2>/dev/null; then
                    log_message "INFO" "Sending SIGUSR1 to daemon (PID: $daemon_pid)"
                    kill -USR1 "$daemon_pid"
                else
                    log_message "ERROR" "Daemon not running, cannot send SIGUSR1"
                fi
            else
                log_message "ERROR" "Daemon PID file not found"
            fi
        else
            log_message "INFO" "Auto-wipe countdown cancelled - system is disarmed"
        fi
        
        # Cleanup countdown PID file
        rm -f /tmp/wipe-countdown.pid
    ) &
    
    local bg_pid=$!
    echo "$bg_pid" > /tmp/wipe-countdown.pid
    
    log_message "INFO" "Auto-wipe countdown started: ${AUTO_WIPE_TIMEOUT}s"
}

# =============================================================================
# Main Script
# =============================================================================

log_message "INFO" "USB Arming Script started"

# Check if already armed - if so, re-arm and reset timer
if [[ -f "$ARMED_FLAG" ]]; then
    log_message "INFO" "System was already ARMED - re-arming and resetting timer"
else
    log_message "INFO" "System was not armed - arming now"
fi

# Kill any existing countdown process
kill_existing_countdown

# Create the armed flag file with secure permissions
touch "$ARMED_FLAG"
chmod 600 "$ARMED_FLAG"

log_message "INFO" "USB INSERTED — System is now ARMED"

# Start the auto-wipe countdown in background
start_auto_wipe_countdown

log_message "INFO" "USB Arming Script completed"

exit 0
