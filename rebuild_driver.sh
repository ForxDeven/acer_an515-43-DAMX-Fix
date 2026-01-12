#!/bin/bash
set -e
echo "Starting Driver Rebuild & Recovery..."

# 1. Rebuild Driver
# We skip dnf since kernel-devel is already installed
echo "Rebuilding driver..."
cd /home/ali/DAMX-Fix/driver_src
make clean
make
sudo make install

# 2. Ensure cleaner environment before loading
echo "Ensuring conflicting services are down..."
sudo systemctl stop tuned power-profiles-daemon 2>/dev/null || true

# 3. Reload
echo "Reloading driver..."
sudo modprobe -r linuwu_sense 2>/dev/null || true
sudo modprobe linuwu_sense nitro_v4=1

# 4. Verify
if lsmod | grep -q linuwu; then
    echo "Driver loaded successfully."
    cat /sys/module/linuwu_sense/parameters/nitro_v4
else
    echo "ERROR: Driver failed to load."
    exit 1
fi

echo "Recopying persistence settings to daemon directory (just in case)..."
# Ensure the settings file dir exists
sudo mkdir -p /etc/DAMX_Daemon

echo "SUCCESS: Driver rebuilt and loaded. You can now open DAMX."
