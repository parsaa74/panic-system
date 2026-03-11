# Panic Wipe System — Full Simulation Guide for GitHub Codespaces
### For Journalists & Activists | USB-Triggered + Keybinding-Confirmed Data Wipe

---

> **Purpose of this document:** This guide walks you through understanding, building, and fully simulating a crisis data-wipe system inside GitHub Codespaces. The system is designed to protect sensitive data for journalists and activists operating under threat of device seizure by authoritarian or coercive actors. You will learn what every component does, how to wire them together, how to simulate them without physical hardware, and how to safely test the full flow end to end.

---

## Table of Contents

1. [Understanding the System Architecture](#1-understanding-the-system-architecture)
2. [Why GitHub Codespaces for Simulation](#2-why-github-codespaces-for-simulation)
3. [Setting Up Your Codespace](#3-setting-up-your-codespace)
4. [Project Folder Structure](#4-project-folder-structure)
5. [Component 1 — The Wipe Daemon](#5-component-1--the-wipe-daemon)
6. [Component 2 — The USB Arming Script](#6-component-2--the-usb-arming-script)
7. [Component 3 — The Keybinding Confirmation Script](#7-component-3--the-keybinding-confirmation-script)
8. [Component 4 — The Wipe Script (Dummy Version for Testing)](#8-component-4--the-wipe-script-dummy-version-for-testing)
9. [Component 5 — The udev Rule (Reference Only)](#9-component-5--the-udev-rule-reference-only)
10. [Component 6 — The xbindkeys Config (Reference Only)](#10-component-6--the-xbindkeys-config-reference-only)
11. [Component 7 — The Systemd Service (Reference Only)](#11-component-7--the-systemd-service-reference-only)
12. [Simulating the Full Flow in Codespaces](#12-simulating-the-full-flow-in-codespaces)
13. [Testing Every Failure and Edge Case](#13-testing-every-failure-and-edge-case)
14. [Using the GitHub Copilot / LLM Extension Effectively](#14-using-the-github-copilot--llm-extension-effectively)
15. [Understanding Security Properties of This Design](#15-understanding-security-properties-of-this-design)
16. [Hardening Notes for Real Deployment](#16-hardening-notes-for-real-deployment)
17. [Full Script Reference (Copy-Paste Ready)](#17-full-script-reference-copy-paste-ready)
18. [Glossary of Terms](#18-glossary-of-terms)
19. [Troubleshooting](#19-troubleshooting)

---

## 1. Understanding the System Architecture

Before writing a single line of code, it is critical to deeply understand what the system does and why it is designed the way it is. This is not just a technical exercise — the design choices directly affect the journalist's safety.

### The Core Problem

A journalist stores sensitive files, sources, communications, or encryption keys on a laptop. A state actor (police, intelligence agency, paramilitary) raids their location. The journalist has seconds, perhaps a minute at most, to respond. Fumbling with menus or typing commands is not realistic under that kind of stress and time pressure. The system must require the minimum possible number of deliberate actions from the journalist while making accidental activation extremely unlikely.

### The Solution: Two-Factor Physical Confirmation

The system uses two independent physical factors that must both be present simultaneously to trigger the wipe:

- **Factor 1:** A specific USB device must be physically plugged in. This is something the journalist *has*.
- **Factor 2:** A specific keyboard shortcut must be pressed. This is something the journalist *knows* and *does*.

Neither factor alone triggers anything. The USB alone does nothing. The keyboard shortcut alone does nothing. Only both together — USB present, then shortcut pressed — causes the wipe to execute. This makes accidental activation nearly impossible while keeping intentional activation very fast.

### The Full Event Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                        NORMAL STATE                             │
│  Wipe daemon running silently in background                     │
│  No armed flag present                                          │
│  Keybinding is completely inert                                 │
└─────────────────────────┬───────────────────────────────────────┘
                          │
                          │  Journalist plugs in specific USB
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                        ARMED STATE                              │
│  udev detects the specific USB vendor/product ID                │
│  Fires arm-wipe.sh                                              │
│  Creates /run/wipe-armed flag file (in RAM)                     │
│  Optional: starts countdown timer (e.g. 30 seconds)            │
└─────────────────────────┬───────────────────────────────────────┘
                          │
           ┌──────────────┼──────────────┐
           │              │              │
    Shortcut       Timer expires    USB removed
    pressed        (if enabled)    before shortcut
           │              │              │
           ▼              ▼              ▼
        WIPE           AUTO-WIPE     DISARMED
       EXECUTES        EXECUTES      (flag deleted)
```

### Why the Flag Lives in RAM (`/run/`)

The `/run/` directory is a `tmpfs` — a RAM-based filesystem. It is completely erased every time the machine powers off or reboots. This means:

- If the journalist reboots under pressure before the USB is inserted, the system is automatically disarmed.
- There is no persistent "arming" that could confuse the system on next boot.
- Forensics cannot find the armed flag on disk after the fact.

---

## 2. Why GitHub Codespaces for Simulation

GitHub Codespaces gives you a full Debian/Ubuntu Linux environment running in a container in the cloud, accessible entirely through your browser. You get:

- A real Bash shell with `sudo` access
- A full filesystem you can write to
- The ability to run background processes and daemons
- A built-in VS Code editor
- The ability to install packages with `apt`
- An integrated terminal

### What Codespaces Cannot Simulate

| Feature | Codespaces | Workaround |
|---|---|---|
| Physical USB detection | ❌ No hardware access | Manually run `arm-wipe.sh` or `touch /run/wipe-armed` |
| udev rules | ❌ No udev in containers | Simulate with a script |
| xbindkeys GUI hotkeys | ❌ No display server | Call `confirm-wipe.sh` directly from terminal |
| systemd services | ⚠️ Limited | Run daemon manually as background process |
| Actual disk wipe | ✅ Can simulate safely | Use a dummy wipe script that logs instead |

The critical point: **everything except the physical USB insertion can be tested directly.** And even USB insertion is fully simulatable by running the arm script manually.

---

## 3. Setting Up Your Codespace

### Step 1: Create a GitHub Account

If you do not already have one, go to [github.com](https://github.com) and sign up. A free account gives you 60 hours per month of Codespaces usage, which is more than enough for this simulation.

### Step 2: Create a New Repository

1. Click the **+** icon in the top right corner of GitHub
2. Select **New repository**
3. Name it something innocuous, e.g. `system-utils` or `config-scripts`
4. Set it to **Private** — important, do not make this public
5. Check **Add a README file**
6. Click **Create repository**

> ⚠️ **Security note:** Even in simulation, keep this repository private. The scripts themselves are not harmful, but their purpose and structure should not be publicly visible.

### Step 3: Open in Codespaces

1. On your new repository page, click the green **Code** button
2. Select the **Codespaces** tab
3. Click **Create codespace on main**
4. Wait approximately 30–60 seconds for the environment to initialize
5. A browser-based VS Code editor will open with a terminal at the bottom

### Step 4: Verify Your Environment

In the terminal at the bottom of the Codespace, run:

```bash
uname -a
# Should show: Linux ... x86_64 GNU/Linux

whoami
# Should show: codespace (or similar)

sudo whoami
# Should show: root (confirms sudo access)

bash --version
# Should show Bash 5.x
```

### Step 5: Install Useful Tools

```bash
sudo apt update -q

# Install tools we'll use
sudo apt install -y \
  tree \       # visualize folder structures
  procps \     # process management (ps, kill)
  util-linux \ # basic system utilities
  inotify-tools  # optional: watch for file changes
```

---

## 4. Project Folder Structure

Before writing any scripts, set up a clean folder structure. This mirrors what you would have on a real system, but contained in a project directory for easy simulation.

```bash
mkdir -p ~/panic-system/{bin,logs,config,test}
cd ~/panic-system
```

The final structure will look like this:

```
~/panic-system/
├── bin/
│   ├── arm-wipe.sh          # Simulates what udev triggers on USB insert
│   ├── confirm-wipe.sh      # What the keybinding calls
│   ├── wipe-daemon.sh       # The background daemon waiting for signal
│   └── wipe-execute.sh      # The actual wipe logic (dummy version for testing)
├── config/
│   ├── xbindkeysrc          # Reference xbindkeys config
│   ├── wipe-daemon.service  # Reference systemd unit file
│   └── udev-rule.rules      # Reference udev rule
├── logs/
│   └── wipe.log             # All events get logged here during simulation
└── test/
    ├── run-full-test.sh     # Automated test of the full flow
    └── test-cases.md        # Manual test checklist
```

Create the structure now:

```bash
mkdir -p ~/panic-system/{bin,logs,config,test}
touch ~/panic-system/logs/wipe.log
echo "Panic system simulation initialized at $(date)" >> ~/panic-system/logs/wipe.log
```

---

## 5. Component 1 — The Wipe Daemon

The wipe daemon is the most important component. It runs silently in the background from the moment the computer boots. It does nothing until it receives a specific Unix signal (`SIGUSR1`). When it receives that signal, it immediately executes the wipe.

### What is a Daemon?

A daemon is a background process that runs continuously without user interaction. It has no terminal, no window, and produces no output unless you look at its logs. On a real Linux system, systemd manages daemons. In our simulation, we will run it as a background process in the terminal.

### What is a Unix Signal?

Unix signals are a form of inter-process communication (IPC). They allow one process to send a simple notification to another process. Common signals include:

| Signal | Number | Default Meaning |
|---|---|---|
| `SIGTERM` | 15 | Politely ask process to terminate |
| `SIGKILL` | 9 | Forcefully kill process immediately |
| `SIGUSR1` | 10 | User-defined — we use this to trigger the wipe |
| `SIGUSR2` | 12 | User-defined — could be used for disarm |
| `SIGHUP` | 1 | Hangup — often used to reload config |

We use `SIGUSR1` because it has no default behavior — the process must explicitly define what it does when it receives it. This means the daemon will not accidentally respond to any normal system signal.

### The Wipe Daemon Script

Create the file:

```bash
nano ~/panic-system/bin/wipe-daemon.sh
```

Paste this content:

```bash
#!/bin/bash
# =============================================================================
# wipe-daemon.sh
# Background daemon that waits for SIGUSR1 signal, then executes wipe.
# On a real system: started by systemd at boot.
# In simulation: started manually as a background process.
# =============================================================================

# --- Configuration ---
PID_FILE="/tmp/wipe-daemon.pid"
ARMED_FLAG="/tmp/wipe-armed"         # Using /tmp instead of /run for Codespaces
LOG_FILE="$HOME/panic-system/logs/wipe.log"
WIPE_SCRIPT="$HOME/panic-system/bin/wipe-execute.sh"

# --- Logging function ---
log() {
  local message="$1"
  local timestamp
  timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$timestamp] DAEMON: $message" | tee -a "$LOG_FILE"
}

# --- Cleanup on exit ---
cleanup() {
  log "Daemon shutting down. Removing PID file."
  rm -f "$PID_FILE"
  exit 0
}

# --- Wipe execution function ---
# This is called when SIGUSR1 is received
execute_wipe() {
  log "⚠️  WIPE SIGNAL RECEIVED — Verifying armed state..."

  if [ ! -f "$ARMED_FLAG" ]; then
    log "❌ ABORT: System was not armed. Wipe cancelled."
    return
  fi

  log "✅ Armed state confirmed. Executing wipe NOW."
  log "---------------------------------------------------"

  # Remove the armed flag immediately so it cannot be re-triggered
  rm -f "$ARMED_FLAG"

  # Execute the wipe script
  bash "$WIPE_SCRIPT"

  log "---------------------------------------------------"
  log "Wipe script completed."
}

# --- Register signal trap ---
# This tells bash: when you receive SIGUSR1, call execute_wipe()
trap 'execute_wipe' USR1

# --- Register cleanup on normal exit ---
trap 'cleanup' TERM INT

# --- Write PID to file so other scripts can find this process ---
echo $$ > "$PID_FILE"
log "Daemon started. PID: $$. PID file: $PID_FILE"
log "Waiting for SIGUSR1 signal to execute wipe..."
log "System is currently DISARMED."

# --- Main loop ---
# The daemon parks here, checking every 5 seconds
# The trap above interrupts this loop when a signal arrives
while true; do
  sleep 5 &       # Sleep in background so signal can interrupt it
  wait $!         # Wait for the background sleep — signal interrupts this wait
done
```

Make it executable:

```bash
chmod +x ~/panic-system/bin/wipe-daemon.sh
```

### Understanding the Signal Trap Pattern

The key pattern in the daemon is this:

```bash
while true; do
  sleep 5 &
  wait $!
done
```

A naive `while true; do sleep 5; done` would NOT work, because bash does not process signals while the foreground `sleep` is running. By running `sleep` in the **background** (`sleep 5 &`) and then using `wait` to wait for it, bash is in a "waitable" state where it can receive and process the signal immediately. This is a standard pattern for signal-responsive bash daemons.

---

## 6. Component 2 — The USB Arming Script

On a real system, this script is called by `udev` when the specific USB device is inserted. In simulation, you run it manually to simulate USB insertion.

### What the Arming Script Does

1. Creates the armed flag file at `/tmp/wipe-armed` (or `/run/wipe-armed` on real system)
2. Logs the event
3. Optionally: starts a countdown timer that auto-triggers the wipe if the keybinding is not pressed in time

### Create the Script

```bash
nano ~/panic-system/bin/arm-wipe.sh
```

```bash
#!/bin/bash
# =============================================================================
# arm-wipe.sh
# Simulates the effect of a udev rule firing when the panic USB is inserted.
# On a real system: called by /etc/udev/rules.d/99-panic-usb.rules
# In simulation: run manually to simulate USB insertion.
# =============================================================================

ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$HOME/panic-system/logs/wipe.log"
AUTO_WIPE_TIMEOUT=30    # seconds before auto-wipe if keybinding not pressed
                         # set to 0 to disable auto-wipe timeout

log() {
  local message="$1"
  local timestamp
  timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$timestamp] ARM: $message" | tee -a "$LOG_FILE"
}

# Check if already armed
if [ -f "$ARMED_FLAG" ]; then
  log "System was already armed. Re-arming (resetting timer)."
  rm -f "$ARMED_FLAG"
fi

# Set the armed flag
touch "$ARMED_FLAG"
chmod 600 "$ARMED_FLAG"
log "🔑 USB INSERTED — System is now ARMED."
log "Press the keybinding to confirm wipe, or remove USB to disarm."

# Optional: Auto-wipe countdown
if [ "$AUTO_WIPE_TIMEOUT" -gt 0 ]; then
  log "⏱️  Auto-wipe will trigger in ${AUTO_WIPE_TIMEOUT} seconds if not confirmed."

  # Run the countdown in the background
  (
    sleep "$AUTO_WIPE_TIMEOUT"
    if [ -f "$ARMED_FLAG" ]; then
      log "⏰ TIMEOUT REACHED — Auto-triggering wipe (no confirmation received)."
      PID_FILE="/tmp/wipe-daemon.pid"
      if [ -f "$PID_FILE" ]; then
        kill -USR1 "$(cat "$PID_FILE")"
      fi
    else
      log "Timeout reached but system was already disarmed. No action taken."
    fi
  ) &

  log "Countdown PID: $! (running in background)"
fi
```

```bash
chmod +x ~/panic-system/bin/arm-wipe.sh
```

### Simulating USB Removal (Disarm)

On a real system, a second udev rule fires when the USB is removed and deletes the armed flag. In simulation:

```bash
# Simulate USB removal (disarm)
rm -f /tmp/wipe-armed
echo "System disarmed — USB removed simulation"
```

Or create a disarm script:

```bash
nano ~/panic-system/bin/disarm.sh
```

```bash
#!/bin/bash
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$HOME/panic-system/logs/wipe.log"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] DISARM: $1" | tee -a "$LOG_FILE"
}

if [ -f "$ARMED_FLAG" ]; then
  rm -f "$ARMED_FLAG"
  log "🔓 USB REMOVED — System is now DISARMED."
else
  log "System was already disarmed. Nothing to do."
fi
```

```bash
chmod +x ~/panic-system/bin/disarm.sh
```

---

## 7. Component 3 — The Keybinding Confirmation Script

This is the script that the keybinding calls. On a real system, `xbindkeys` listens for the key combo and executes this script. In simulation, you call it manually from the terminal.

### What the Confirmation Script Does

1. Checks if the armed flag exists — if not, exits silently
2. If armed, sends `SIGUSR1` to the wipe daemon
3. Logs the confirmation event

### Create the Script

```bash
nano ~/panic-system/bin/confirm-wipe.sh
```

```bash
#!/bin/bash
# =============================================================================
# confirm-wipe.sh
# Called by xbindkeys when the panic keybinding is pressed.
# On a real system: xbindkeys executes this on keypress.
# In simulation: run manually to simulate keybinding press.
#
# CRITICAL DESIGN PROPERTY:
# If the USB is not inserted (armed flag absent), this script does NOTHING
# and exits with no output. To an observer, it looks like the keybinding
# does not exist or does nothing. This protects against coerced key presses.
# =============================================================================

ARMED_FLAG="/tmp/wipe-armed"
PID_FILE="/tmp/wipe-daemon.pid"
LOG_FILE="$HOME/panic-system/logs/wipe.log"

log() {
  local message="$1"
  local timestamp
  timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$timestamp] CONFIRM: $message" | tee -a "$LOG_FILE"
}

# --- Check 1: Is the system armed? ---
if [ ! -f "$ARMED_FLAG" ]; then
  # Silent exit — do NOT log this in production (logging a "not armed" state
  # could reveal that a keybinding was pressed, which is information)
  exit 0
fi

# --- Check 2: Is the wipe daemon running? ---
if [ ! -f "$PID_FILE" ]; then
  log "❌ ERROR: Wipe daemon PID file not found at $PID_FILE"
  log "Is the wipe daemon running? Check with: ps aux | grep wipe-daemon"
  exit 1
fi

DAEMON_PID=$(cat "$PID_FILE")

# Verify the PID actually corresponds to a running process
if ! kill -0 "$DAEMON_PID" 2>/dev/null; then
  log "❌ ERROR: PID $DAEMON_PID in PID file is not a running process."
  log "The wipe daemon may have crashed. Restart it."
  exit 1
fi

# --- All checks passed: Send the signal ---
log "🚨 KEYBINDING CONFIRMED — Sending SIGUSR1 to daemon PID $DAEMON_PID"
kill -USR1 "$DAEMON_PID"

log "Signal sent. Wipe should be executing now."
```

```bash
chmod +x ~/panic-system/bin/confirm-wipe.sh
```

---

## 8. Component 4 — The Wipe Script (Dummy Version for Testing)

This is the script that actually performs the destructive action. **For simulation and testing, we use a dummy version that logs what it would do without actually destroying anything.** You should always test with the dummy version until you are fully confident the flow works.

### Create the Dummy Wipe Script

```bash
nano ~/panic-system/bin/wipe-execute.sh
```

```bash
#!/bin/bash
# =============================================================================
# wipe-execute.sh — DUMMY/SIMULATION VERSION
# On a real system: this would run shred, cryptsetup luksErase, rm -rf, etc.
# In simulation: this logs what would happen and creates a visible marker.
# =============================================================================

LOG_FILE="$HOME/panic-system/logs/wipe.log"
SIMULATION_MODE=true   # Set to false only on real deployment

log() {
  local message="$1"
  local timestamp
  timestamp=$(date '+%Y-%m-%d %H:%M:%S')
  echo "[$timestamp] WIPE: $message" | tee -a "$LOG_FILE"
}

log "=============================================="
log "WIPE SCRIPT STARTED"
log "=============================================="

if [ "$SIMULATION_MODE" = true ]; then
  log "[SIMULATION] This is a dry run. No data will be destroyed."
  log "[SIMULATION] On a real system, the following would happen:"
  log "[SIMULATION] 1. shred -vfz -n 3 /path/to/sensitive/files"
  log "[SIMULATION] 2. cryptsetup luksErase /dev/sda (if using LUKS)"
  log "[SIMULATION] 3. rm -rf /home/user/.gnupg /home/user/.ssh"
  log "[SIMULATION] 4. shred /etc/crypttab"
  log "[SIMULATION] 5. systemctl poweroff"
  log "[SIMULATION] Wipe simulation complete ✅"

  # Create a visible marker so you know it ran
  echo "WIPE WAS TRIGGERED AT $(date)" > /tmp/wipe-triggered.marker
  log "[SIMULATION] Marker created at /tmp/wipe-triggered.marker"
else
  # ============================================================
  # REAL WIPE LOGIC — Only uncomment when deploying for real
  # ============================================================
  # log "Beginning destructive wipe. This cannot be undone."
  #
  # # Overwrite sensitive directories
  # find /home -type f -exec shred -vfz -n 1 {} \;
  #
  # # Wipe LUKS header if applicable
  # # cryptsetup luksErase /dev/sda2
  #
  # # Remove SSH keys, GPG keys
  # shred -vfz -n 3 /home/*/.gnupg/secring.gpg 2>/dev/null
  # shred -vfz -n 3 /home/*/.ssh/id_* 2>/dev/null
  #
  # # Power off immediately
  # systemctl poweroff --force
  log "ERROR: SIMULATION_MODE is false but real wipe logic is commented out."
  log "Edit wipe-execute.sh to enable real wipe logic before deploying."
fi

log "=============================================="
log "WIPE SCRIPT ENDED"
log "=============================================="
```

```bash
chmod +x ~/panic-system/bin/wipe-execute.sh
```

---

## 9. Component 5 — The udev Rule (Reference Only)

This component does not run in Codespaces because there is no hardware or udev daemon. It is documented here so you understand it and can deploy it on a real system.

### What is udev?

`udev` is the Linux device manager. It monitors the kernel's device event stream and fires rules when hardware is connected or disconnected. Every time you plug in a USB drive, udev is what detects it, assigns it a device name like `/dev/sdb`, and mounts it.

### Finding Your USB's Vendor and Product ID

On a real Linux system:

```bash
# List all USB devices
lsusb

# Example output:
# Bus 001 Device 001: ID 1d6b:0002 Linux Foundation 2.0 root hub
# Bus 001 Device 003: ID 0781:5583 SanDisk Corp. Ultra Fit
#                         ^^^^ ^^^^
#                         │    │
#                         │    └── Product ID
#                         └─────── Vendor ID

# For more detail on a specific device:
udevadm info /dev/sdb
```

### The udev Rule File

```bash
# /etc/udev/rules.d/99-panic-usb.rules
# This file goes on the REAL system, not in Codespaces

# Rule 1: When the specific USB is INSERTED, arm the system
ACTION=="add", \
  SUBSYSTEM=="usb", \
  ATTR{idVendor}=="0781", \
  ATTR{idProduct}=="5583", \
  RUN+="/usr/local/bin/arm-wipe.sh"

# Rule 2: When the specific USB is REMOVED, disarm the system
ACTION=="remove", \
  SUBSYSTEM=="usb", \
  ATTR{idVendor}=="0781", \
  ATTR{idProduct}=="5583", \
  RUN+="/usr/local/bin/disarm.sh"
```

### Applying udev Rules on a Real System

```bash
# Copy your rule file
sudo cp config/udev-rule.rules /etc/udev/rules.d/99-panic-usb.rules

# Reload udev rules
sudo udevadm control --reload-rules
sudo udevadm trigger

# Test by plugging in the USB and checking:
journalctl -f  # watch for log entries from arm-wipe.sh
```

---

## 10. Component 6 — The xbindkeys Config (Reference Only)

`xbindkeys` is the tool that listens for keyboard shortcuts and executes scripts. It works on X11 (Xorg) display servers, which most Linux desktops use. It does not work in Codespaces (no display server), but this is the configuration you would use on a real system.

### The Config File: `~/.xbindkeysrc`

```bash
# ~/.xbindkeysrc
# xbindkeys configuration file
# Each binding is two lines: command in quotes, then key combo

# ---------------------------------------------------------------
# Panic wipe confirmation
# Change the key combo to whatever feels natural and memorable
# but is not something you would press accidentally
# ---------------------------------------------------------------
"/usr/local/bin/confirm-wipe.sh"
    Control+alt+F12

# Alternative options (uncomment one):
# "/usr/local/bin/confirm-wipe.sh"
#     super + F1
#
# "/usr/local/bin/confirm-wipe.sh"
#     Mod4 + Mod1 + Delete
```

### Finding the Right Key Combo

On a real system with a display:

```bash
# This opens a helper window — press your desired combo
# and it outputs the exact string to use in .xbindkeysrc
xbindkeys --key
```

### Starting and Managing xbindkeys

```bash
# Start it
xbindkeys

# Reload config after editing (without restarting)
killall -HUP xbindkeys

# Check if it's running
pgrep -x xbindkeys

# Stop it
killall xbindkeys
```

### Autostart on Login

```bash
# Create autostart desktop entry
mkdir -p ~/.config/autostart
cat > ~/.config/autostart/xbindkeys.desktop << 'EOF'
[Desktop Entry]
Type=Application
Name=xbindkeys
Comment=Custom keybindings
Exec=xbindkeys
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF
```

---

## 11. Component 7 — The Systemd Service (Reference Only)

On a real system, the wipe daemon must start automatically at boot and restart if it crashes. Systemd handles this.

### The Service Unit File

```ini
# /etc/systemd/system/wipe-daemon.service

[Unit]
Description=System security daemon
# Innocuous name — does not reveal purpose
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/wipe-daemon.sh
Restart=always
RestartSec=5
# Run as root so it can access /run/ and execute wipe commands
User=root

# Security hardening (optional but recommended)
NoNewPrivileges=true
ProtectSystem=false
ProtectHome=false

[Install]
WantedBy=multi-user.target
```

### Installing the Service on a Real System

```bash
# Copy service file
sudo cp config/wipe-daemon.service /etc/systemd/system/

# Reload systemd
sudo systemctl daemon-reload

# Enable (start at boot)
sudo systemctl enable wipe-daemon

# Start now
sudo systemctl start wipe-daemon

# Check status
sudo systemctl status wipe-daemon

# View logs
journalctl -u wipe-daemon -f
```

---

## 12. Simulating the Full Flow in Codespaces

Now that all components are created, here is how to run a complete end-to-end simulation in your Codespace terminal.

### Terminal Setup

The Codespace terminal supports multiple tabs or split panes. For the best simulation experience, open **3 terminals**:

- **Terminal 1:** Daemon (watch it run)
- **Terminal 2:** Log watcher (see events in real time)
- **Terminal 3:** Your "hands" (simulate USB insert and keybinding)

To open multiple terminals in the Codespace VS Code interface:
- Click the `+` button in the terminal panel
- Or press `Ctrl+Shift+5` to split the terminal

---

### Terminal 2: Start the Log Watcher

```bash
# In Terminal 2 — watch the log file in real time
tail -f ~/panic-system/logs/wipe.log
```

This will show every event as it happens.

---

### Terminal 1: Start the Wipe Daemon

```bash
# In Terminal 1 — start the daemon
bash ~/panic-system/bin/wipe-daemon.sh
```

You should see output like:
```
[2024-01-15 10:23:01] DAEMON: Daemon started. PID: 12345. PID file: /tmp/wipe-daemon.pid
[2024-01-15 10:23:01] DAEMON: Waiting for SIGUSR1 signal to execute wipe...
[2024-01-15 10:23:01] DAEMON: System is currently DISARMED.
```

The daemon is now parked and waiting. It will sit here until it receives a signal.

---

### Terminal 3: Run the Full Simulation

#### Step 1 — Verify the daemon is running

```bash
cat /tmp/wipe-daemon.pid
# Should print a PID number

ps aux | grep wipe-daemon | grep -v grep
# Should show the running process
```

#### Step 2 — Test the keybinding does nothing without USB

```bash
# Try to confirm wipe — should do nothing (no armed flag)
bash ~/panic-system/bin/confirm-wipe.sh
echo "Exit code: $?"
# Should show exit code 0 and no wipe
```

Check the log — nothing should appear (or you should see a note if you kept the log line in).

#### Step 3 — Simulate USB insertion (arm the system)

```bash
bash ~/panic-system/bin/arm-wipe.sh
```

In Terminal 2 (log watcher) you should see:
```
[2024-01-15 10:23:15] ARM: 🔑 USB INSERTED — System is now ARMED.
```

#### Step 4 — Verify the armed flag exists

```bash
ls -la /tmp/wipe-armed
# Should show the file exists
```

#### Step 5 — Press the "keybinding" (simulate it)

```bash
bash ~/panic-system/bin/confirm-wipe.sh
```

Watch Terminal 1 (daemon) and Terminal 2 (logs). You should see:
```
[2024-01-15 10:23:22] CONFIRM: 🚨 KEYBINDING CONFIRMED — Sending SIGUSR1 to daemon PID 12345
[2024-01-15 10:23:22] DAEMON: ⚠️  WIPE SIGNAL RECEIVED — Verifying armed state...
[2024-01-15 10:23:22] DAEMON: ✅ Armed state confirmed. Executing wipe NOW.
[2024-01-15 10:23:22] WIPE: WIPE SCRIPT STARTED
[2024-01-15 10:23:22] WIPE: [SIMULATION] This is a dry run.
...
```

#### Step 6 — Verify the wipe marker was created

```bash
cat /tmp/wipe-triggered.marker
# Should show: WIPE WAS TRIGGERED AT [timestamp]
```

🎉 **The full flow works.** You have successfully simulated a USB-triggered, keybinding-confirmed wipe.

---

### Step 7 — Test the Auto-Wipe Timeout (Optional)

Reset everything and test the countdown:

```bash
# Reset
rm -f /tmp/wipe-armed /tmp/wipe-triggered.marker

# Restart the daemon
# In Terminal 1: Ctrl+C, then re-run the daemon

# Arm the system
bash ~/panic-system/bin/arm-wipe.sh

# Wait 30 seconds WITHOUT pressing the keybinding
# Watch the logs — auto-wipe should trigger automatically
```

---

## 13. Testing Every Failure and Edge Case

A security-critical system must be tested beyond the happy path. Here are all the important edge cases to verify.

### Test Matrix

| Test | Setup | Action | Expected Result |
|---|---|---|---|
| Normal wipe | Daemon running, USB in | Press keybinding | Wipe executes |
| No USB, keybinding pressed | No armed flag | Press keybinding | Silent no-op |
| USB in, no keybinding | Armed flag present, wait | Nothing | Nothing (or auto-wipe if timeout enabled) |
| USB removed before keybinding | Insert then remove USB | Press keybinding | No-op (flag deleted) |
| Daemon not running | No daemon | Press keybinding | Error logged |
| Double confirmation | Arm, confirm once | Confirm again | Second confirm is no-op (flag already deleted) |
| Reboot between arm and confirm | Arm system, reboot | Boot up | System is disarmed (flag in /tmp vanished) |

### Running Each Test

#### Test: USB Removed Before Keybinding

```bash
# Reset state
rm -f /tmp/wipe-armed /tmp/wipe-triggered.marker

# Arm
bash ~/panic-system/bin/arm-wipe.sh

# Disarm (simulate USB removal)
bash ~/panic-system/bin/disarm.sh

# Try to confirm — should do nothing
bash ~/panic-system/bin/confirm-wipe.sh

# Check no marker was created
ls /tmp/wipe-triggered.marker 2>/dev/null && echo "FAIL" || echo "PASS — no wipe"
```

#### Test: Double Confirmation

```bash
rm -f /tmp/wipe-armed /tmp/wipe-triggered.marker

bash ~/panic-system/bin/arm-wipe.sh
bash ~/panic-system/bin/confirm-wipe.sh   # Should trigger wipe
bash ~/panic-system/bin/confirm-wipe.sh   # Should do nothing (already disarmed by wipe)
```

#### Test: Daemon Crash Recovery

```bash
# Kill the daemon
kill $(cat /tmp/wipe-daemon.pid)

# Arm the system
bash ~/panic-system/bin/arm-wipe.sh

# Try to confirm — should get an error
bash ~/panic-system/bin/confirm-wipe.sh

# Check logs for error message
tail -5 ~/panic-system/logs/wipe.log
```

---

## 14. Using the GitHub Copilot / LLM Extension Effectively

If you have the GitHub Copilot extension or another LLM extension installed in your Codespace, you can use it to extend, debug, and improve the system. Here is how to get the most out of it.

### Installing GitHub Copilot in Codespaces

1. In the Codespace VS Code, click the **Extensions** icon in the left sidebar (four squares)
2. Search for **GitHub Copilot**
3. Click **Install**
4. Sign in with your GitHub account when prompted (requires a Copilot subscription or free trial)

### Effective Prompts for This Project

When using the Copilot Chat panel (`Ctrl+Shift+I`), these prompts work well:

#### Understanding a Script
```
Explain this script line by line. Focus on the signal handling and trap mechanism:
[paste wipe-daemon.sh]
```

#### Improving Error Handling
```
Add robust error handling to this script. It should:
- Verify all dependencies exist before starting
- Log all errors to the log file
- Exit with meaningful exit codes
[paste any script]
```

#### Generating a Test Script
```
Write a bash test script that verifies all these conditions:
1. The wipe daemon starts and writes a PID file
2. The confirm script does nothing when no armed flag exists
3. The confirm script sends a signal when armed flag exists
4. The wipe marker is created after a full run
Use exit codes to report pass/fail for each test.
```

#### Adapting for a Different Wipe Strategy
```
Modify wipe-execute.sh to use the following real wipe strategy instead of the dummy simulation:
1. Use 'shred' on all files in /home/user/Documents
2. Use 'wipe' on /home/user/.ssh and /home/user/.gnupg
3. Write zeroes to the first 10MB of /dev/sda to corrupt the partition table
4. Power off immediately
Add safety checks to ensure this only runs if a confirmation variable is set.
```

#### Security Review
```
Review this bash script for security vulnerabilities. Consider:
- Race conditions in file operations
- PID file attacks (TOCTOU)
- Signal delivery reliability
- What happens if the system is suspended/hibernated while armed
[paste any script]
```

### Working with the Inline Chat

Place your cursor inside a function and press `Ctrl+I` to open inline chat. For example:

- Put cursor inside `execute_wipe()` and ask: *"Make this function more resistant to being interrupted mid-execution"*
- Put cursor on the `trap` line and ask: *"What are the limitations of bash signal traps and how can I work around them?"*

### Feeding the Entire Project to the LLM

To give the LLM full context about the project:

```bash
# Generate a single file with all scripts concatenated
cat ~/panic-system/bin/*.sh > /tmp/all-scripts.sh
```

Then open `/tmp/all-scripts.sh` and use Copilot Chat with the full file open to ask holistic questions about the system.

---

## 15. Understanding Security Properties of This Design

This section explains the security thinking behind each design decision. Understanding this will help you make informed adaptations.

### Property 1: The Keybinding is Deniable

When the USB is not present, pressing the keybinding does absolutely nothing. There is no error message, no sound, no visual feedback of any kind. This means:

- An attacker who seizes the machine and forces the journalist to press keys cannot determine whether a panic keybinding exists, because pressing it without the USB present produces no observable effect.
- The journalist cannot be coerced into "demonstrating" that the keybinding works unless the attacker also has the USB.

### Property 2: Two Independent Factors Required

Neither the USB alone nor the keybinding alone causes the wipe. Both are required simultaneously. This prevents:

- Accidental wipes caused by an accidental keypress
- Accidental wipes caused by accidentally carrying the wrong USB near the laptop

### Property 3: The Armed State Lives in RAM

`/run/wipe-armed` (or `/tmp/wipe-armed` in our simulation) lives on `tmpfs`, a RAM-based filesystem. This means:

- A normal shutdown or forced reboot erases the armed state with no trace on disk
- Forensic examination of a powered-off disk will never show any evidence of arming, wiping commands, or the flag file

### Property 4: The Wipe is Non-Interactive

Once the wipe executes, it does not ask for confirmation, wait for input, or show progress dialogs. It runs to completion and then powers off. This prevents an attacker from interrupting it by grabbing the keyboard.

### Property 5: The Timeout (Optional) Covers Seizure Scenarios

If the journalist is grabbed before they can press the keybinding, the timeout ensures the wipe still occurs. The timeout should be set to roughly the time it would take for an attacker to physically restrain the journalist but before they could examine the screen.

### Property 6: The Daemon Uses Signals, Not Files

The confirmation mechanism uses Unix signals (`SIGUSR1`) rather than checking a second flag file. This means:

- The confirmation is delivered as an instantaneous kernel event, not a filesystem operation
- There is no "confirmation flag" file that could be created by an attacker to fake a confirmation
- Signals cannot be intercepted or delayed by filesystem permissions

### Threat Model Limitations

This system does not protect against:

- **Pre-seizure remote access:** If an attacker has network access to the machine before the USB is inserted
- **Cold boot attacks:** If the machine is already running with encrypted volumes unlocked and the attacker can quickly capture RAM
- **Compromised kernel or bootloader:** If the machine was already backdoored before setup
- **Legal compulsion after the fact:** Depending on jurisdiction, the journalist may be legally required to provide decryption keys even after a wipe attempt

For full protection, this system should be combined with full-disk encryption (LUKS), a strong passphrase, and a clean system image (so even a wiped machine reveals nothing suspicious).

---

## 16. Hardening Notes for Real Deployment

When deploying on a real system rather than simulating, consider these additional hardening steps.

### Use a Unique, Hard-to-Guess USB

Do not use a mass-market USB drive with default IDs. Instead:

- Use a USB drive whose vendor/product ID is uncommon
- Better: Use a microcontroller (e.g. Arduino with USB) programmed with a custom vendor/product ID — effectively a hardware key

### Script Obfuscation and Naming

Store scripts with innocuous names:
- `wipe-daemon.sh` → `display-helper.sh` or `font-cache-updater.sh`
- `arm-wipe.sh` → `usb-mount-helper.sh`
- `confirm-wipe.sh` → `screenshot.sh`

And store them in non-obvious locations:
- `/usr/lib/systemd/scripts/` (looks like a system file)
- `/usr/share/mime/update-helper` (looks like a MIME type tool)

### Encrypt the Wipe Script Itself

If an attacker examines the filesystem before running the scripts, they should not be able to easily understand what the scripts do. Consider:

```bash
# Encrypt the wipe script
gpg --symmetric --cipher-algo AES256 wipe-execute.sh

# Decrypt and run on trigger (the daemon stores the passphrase in memory only)
gpg --passphrase "$PASSPHRASE" --decrypt wipe-execute.sh.gpg | bash
```

### Use a Hardware Security Module (HSM) or TPM

For maximum security, the wipe passphrase or trigger could be stored in a TPM chip, accessible only if the USB is present.

### Test on a Sacrificial Machine First

Never deploy and rely on the real wipe script without first testing it completely on a machine you do not care about. Verify that the wipe actually makes data unrecoverable using forensic tools like `testdisk` or `photorec` afterward.

### Operational Security (OpSec) Notes

- The USB "panic key" should look like an ordinary USB drive (put some innocuous files on it)
- Keep the USB on your person at all times, not next to the laptop
- Practice the motion until it is muscle memory: insert USB, press keybinding
- Consider a secondary physical backup — e.g. a power strip the journalist can kick, connected to the machine's power, as a "nuclear option" for when there is no time for the wipe to complete

---

## 17. Full Script Reference (Copy-Paste Ready)

This section consolidates all scripts for quick reference.

### `wipe-daemon.sh`

```bash
#!/bin/bash
PID_FILE="/tmp/wipe-daemon.pid"
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$HOME/panic-system/logs/wipe.log"
WIPE_SCRIPT="$HOME/panic-system/bin/wipe-execute.sh"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] DAEMON: $1" | tee -a "$LOG_FILE"; }
cleanup() { log "Shutting down."; rm -f "$PID_FILE"; exit 0; }
execute_wipe() {
  log "⚠️  WIPE SIGNAL RECEIVED"
  [ ! -f "$ARMED_FLAG" ] && log "❌ Not armed. Abort." && return
  log "✅ Armed. Executing wipe."
  rm -f "$ARMED_FLAG"
  bash "$WIPE_SCRIPT"
}

trap 'execute_wipe' USR1
trap 'cleanup' TERM INT
echo $$ > "$PID_FILE"
log "Started. PID: $$. Waiting for signal."
while true; do sleep 5 & wait $!; done
```

### `arm-wipe.sh`

```bash
#!/bin/bash
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$HOME/panic-system/logs/wipe.log"
AUTO_WIPE_TIMEOUT=30

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] ARM: $1" | tee -a "$LOG_FILE"; }
rm -f "$ARMED_FLAG"
touch "$ARMED_FLAG" && chmod 600 "$ARMED_FLAG"
log "🔑 ARMED. Timeout: ${AUTO_WIPE_TIMEOUT}s"

[ "$AUTO_WIPE_TIMEOUT" -gt 0 ] && (
  sleep "$AUTO_WIPE_TIMEOUT"
  [ -f "$ARMED_FLAG" ] && kill -USR1 "$(cat /tmp/wipe-daemon.pid)" && \
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ARM: ⏰ Auto-wipe triggered" >> "$LOG_FILE"
) &
```

### `confirm-wipe.sh`

```bash
#!/bin/bash
ARMED_FLAG="/tmp/wipe-armed"
PID_FILE="/tmp/wipe-daemon.pid"
LOG_FILE="$HOME/panic-system/logs/wipe.log"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] CONFIRM: $1" | tee -a "$LOG_FILE"; }
[ ! -f "$ARMED_FLAG" ] && exit 0
[ ! -f "$PID_FILE" ] && log "❌ No PID file" && exit 1
DAEMON_PID=$(cat "$PID_FILE")
kill -0 "$DAEMON_PID" 2>/dev/null || { log "❌ Daemon not running"; exit 1; }
log "🚨 Confirmed. Signaling PID $DAEMON_PID"
kill -USR1 "$DAEMON_PID"
```

### `disarm.sh`

```bash
#!/bin/bash
ARMED_FLAG="/tmp/wipe-armed"
LOG_FILE="$HOME/panic-system/logs/wipe.log"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] DISARM: $1" | tee -a "$LOG_FILE"; }
[ -f "$ARMED_FLAG" ] && rm -f "$ARMED_FLAG" && log "🔓 Disarmed." || log "Already disarmed."
```

### `wipe-execute.sh` (Dummy)

```bash
#!/bin/bash
LOG_FILE="$HOME/panic-system/logs/wipe.log"
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] WIPE: $1" | tee -a "$LOG_FILE"; }
log "=== WIPE STARTED (SIMULATION) ==="
log "[SIM] Would shred sensitive files"
log "[SIM] Would erase LUKS header"
log "[SIM] Would power off"
echo "WIPE WAS TRIGGERED AT $(date)" > /tmp/wipe-triggered.marker
log "=== WIPE COMPLETE ==="
```

---

## 18. Glossary of Terms

| Term | Definition |
|---|---|
| **Daemon** | A background process that runs continuously without user interaction, typically started at boot |
| **udev** | Linux subsystem that manages device events; fires rules when hardware is connected/disconnected |
| **Vendor ID / Product ID** | Two 4-digit hex numbers that uniquely identify a USB device's manufacturer and model |
| **SIGUSR1** | A user-defined Unix signal with no default behavior; used here to trigger the wipe |
| **Signal trap** | A bash construct that registers a function to be called when a specific signal is received |
| **tmpfs** | A RAM-based filesystem; files stored here are lost on reboot/poweroff |
| **PID** | Process ID; a unique number the kernel assigns to each running process |
| **PID file** | A file containing a process's PID, used by other processes to find and signal it |
| **Armed state** | The system state where the USB has been inserted and the wipe is ready to be confirmed |
| **xbindkeys** | A tool that listens for keyboard shortcuts and executes commands in response |
| **shred** | A Linux command that overwrites files multiple times to make recovery difficult |
| **LUKS** | Linux Unified Key Setup; the standard full-disk encryption system for Linux |
| **systemd** | The init system and service manager used on most modern Linux distributions |
| **Codespaces** | GitHub's cloud-based development environment providing browser-accessible Linux containers |
| **FIFO / Named pipe** | A special file that allows one-directional inter-process communication |
| **IPC** | Inter-Process Communication; mechanisms for processes to exchange data or signals |

---

## 19. Troubleshooting

### "No such file or directory" when running scripts

```bash
# Check the file exists
ls -la ~/panic-system/bin/

# Check it is executable
chmod +x ~/panic-system/bin/*.sh

# Check for Windows line endings (common when pasting from browser)
file ~/panic-system/bin/wipe-daemon.sh
# If it shows "CRLF" line endings:
sed -i 's/\r//' ~/panic-system/bin/*.sh
```

### Wipe daemon does not respond to signal

```bash
# Verify daemon is running
ps aux | grep wipe-daemon | grep -v grep

# Verify PID file is correct
cat /tmp/wipe-daemon.pid
kill -0 $(cat /tmp/wipe-daemon.pid) && echo "Process alive" || echo "Process dead"

# Try sending the signal manually
kill -USR1 $(cat /tmp/wipe-daemon.pid)

# Check the log
tail -20 ~/panic-system/logs/wipe.log
```

### Confirm script exits silently with no action

```bash
# Check if armed flag exists
ls -la /tmp/wipe-armed

# If it doesn't exist, arm first
bash ~/panic-system/bin/arm-wipe.sh

# Then try confirming
bash ~/panic-system/bin/confirm-wipe.sh
```

### Log file is empty

```bash
# Verify the log directory exists
ls -la ~/panic-system/logs/

# Create it if missing
mkdir -p ~/panic-system/logs
touch ~/panic-system/logs/wipe.log

# Restart the daemon
```

### "Permission denied" on /tmp files

```bash
# Check permissions
ls -la /tmp/wipe-*

# Fix ownership
sudo chown $USER /tmp/wipe-*

# Or just delete and re-create
rm -f /tmp/wipe-armed /tmp/wipe-daemon.pid
bash ~/panic-system/bin/wipe-daemon.sh &
```

---

*Document prepared for digital security simulation and education purposes. For real deployment, consult with a professional digital security trainer familiar with your regional threat landscape. Organizations like the Electronic Frontier Foundation (EFF), Committee to Protect Journalists (CPJ), and Access Now provide resources and support for journalists and activists facing digital threats.*
