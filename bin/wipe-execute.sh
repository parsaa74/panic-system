#!/bin/bash
#
# Wipe Execute Script for Panic Wipe System
# Dummy version for testing - only logs, does NOT delete actual files
#

# Configuration
LOG_FILE="$HOME/panic-system/logs/wipe.log"

# Logging function with timestamp
log_message() {
    local message="$1"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] $message" >> "$LOG_FILE"
}

# Main execution
log_message "========================================="
log_message "WIPE EXECUTION STARTED"
log_message "========================================="

# Simulate deletion of sensitive files (only logging, NOT actually deleting)
log_message "[SIMULATION] Would delete: ~/.bash_history"
log_message "[SIMULATION] Would delete: ~/.ssh/authorized_keys"
log_message "[SIMULATION] Would delete: ~/Documents/"
log_message "[SIMULATION] Would delete: ~/panic-system/logs/"

log_message "========================================="
log_message "WIPE EXECUTION COMPLETED"
log_message "========================================="

log_message "WARNING: This was a SIMULATION only. No files were actually deleted."
log_message "To enable real wipe functionality, configure WIPE_MODE='real' in config"

# Exit with success
exit 0
