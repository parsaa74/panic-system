#!/bin/bash
#
# Disarm Script for Panic Wipe System
# Simulates USB removal by deleting the Armed Flag file
#

# Configuration
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$HOME/panic-system/logs/wipe.log"

# Logging function with timestamp
log_message() {
    local message="$1"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $message" >> "$LOG_FILE"
}

# Check if Armed Flag exists
if [ -f "$ARMED_FLAG" ]; then
    # Delete the Armed Flag file (simulating USB removal)
    rm -f "$ARMED_FLAG"
    log_message "USB REMOVED — System is now DISARMED"
    echo "System disarmed. Armed flag removed."
else
    # Armed Flag doesn't exist, system was already disarmed
    log_message "System was already disarmed"
    echo "System was already disarmed. No action taken."
fi
