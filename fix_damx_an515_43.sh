#!/bin/bash
# Fix script for Acer Nitro 5 AN515-43 with DAMX
# This script will load the linuwu_sense driver with the correct parameters

# Don't exit on error - we'll try multiple approaches
set +e

echo "=========================================="
echo "DAMX Fix for Acer Nitro 5 AN515-43"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "Please run this script with sudo:"
    echo "sudo bash fix_damx_an515_43.sh"
    exit 1
fi

# Check if the driver module exists (try current kernel first, then search all)
CURRENT_KERNEL=$(uname -r)
DRIVER_PATH="/usr/lib/modules/${CURRENT_KERNEL}/kernel/drivers/platform/x86/linuwu_sense.ko"

if [ ! -f "$DRIVER_PATH" ]; then
    echo "  Driver not found for current kernel (${CURRENT_KERNEL}), searching other kernel versions..."
    DRIVER_PATH=$(find /usr/lib/modules -name "linuwu_sense.ko" 2>/dev/null | head -1)
    if [ -z "$DRIVER_PATH" ] || [ ! -f "$DRIVER_PATH" ]; then
        echo "ERROR: Driver module not found in any kernel version."
        echo "Please make sure DAMX is installed correctly."
        echo "You may need to reinstall DAMX to rebuild the driver for kernel ${CURRENT_KERNEL}"
        exit 1
    else
        DRIVER_KERNEL=$(echo "$DRIVER_PATH" | cut -d'/' -f5)
        echo "  Found driver for kernel: ${DRIVER_KERNEL}"
        echo "  Note: Driver may need to be rebuilt for current kernel ${CURRENT_KERNEL}"
        echo "  Attempting to load anyway (it may work if kernel ABI is compatible)..."
    fi
else
    echo "  Found driver for current kernel: ${CURRENT_KERNEL}"
fi

echo "Step 1: Checking current driver status..."
if lsmod | grep -q "linuwu_sense"; then
    echo "  Driver is currently loaded. Removing it first..."
    modprobe -r linuwu_sense 2>/dev/null || true
    sleep 2
fi

echo "Step 2: Loading driver with nitro_v4 parameter..."

# First try modprobe (if module is in database)
if modprobe -n linuwu_sense >/dev/null 2>&1; then
    echo "  Attempting to load via modprobe..."
    modprobe linuwu_sense nitro_v4=1
    if [ $? -eq 0 ]; then
        echo "  ✓ Driver loaded successfully with nitro_v4 parameter via modprobe"
    else
        echo "  modprobe failed, trying direct load..."
        # Try loading directly with insmod
        if [ -f "$DRIVER_PATH" ]; then
            insmod "$DRIVER_PATH" nitro_v4=1
            if [ $? -eq 0 ]; then
                echo "  ✓ Driver loaded successfully with nitro_v4 parameter via insmod"
            else
                echo "  ✗ Failed to load driver. The driver may need to be rebuilt for kernel ${CURRENT_KERNEL}"
                echo "  Error: Kernel ABI mismatch or missing dependencies"
                echo "  Solution: Reinstall DAMX to rebuild driver for current kernel"
                exit 1
            fi
        else
            echo "  ✗ Driver file not found. Please reinstall DAMX."
            exit 1
        fi
    fi
else
    echo "  Module not in database, trying direct load..."
    if [ -f "$DRIVER_PATH" ]; then
        echo "  Loading driver from: $DRIVER_PATH"
        insmod "$DRIVER_PATH" nitro_v4=1
        if [ $? -eq 0 ]; then
            echo "  ✓ Driver loaded successfully with nitro_v4 parameter"
        else
            echo "  ✗ Failed to load driver. The driver may need to be rebuilt for kernel ${CURRENT_KERNEL}"
            echo ""
            echo "  IMPORTANT: Your kernel was updated from ${DRIVER_KERNEL:-previous} to ${CURRENT_KERNEL}"
            echo "  The driver needs to be rebuilt for the new kernel version."
            echo ""
            echo "  Please reinstall DAMX to rebuild the driver:"
            echo "    1. Download DAMX setup script"
            echo "    2. Run it and choose option 4 (Reinstall/Update)"
            echo ""
            exit 1
        fi
    else
        echo "  ✗ Driver file not found. Please reinstall DAMX."
        exit 1
    fi
fi

echo "Step 3: Creating modprobe configuration for automatic loading..."
MODPROBE_CONFIG="/etc/modprobe.d/linuwu-sense.conf"
cat > "$MODPROBE_CONFIG" << 'EOF'
# DAMX Configuration for Acer Nitro 5 AN515-43
# Automatically load linuwu_sense with nitro_v4 parameter
options linuwu_sense nitro_v4=1
EOF
echo "  ✓ Created $MODPROBE_CONFIG"

echo "Step 4: Waiting for driver to initialize..."
sleep 3

echo "Step 5: Verifying driver paths..."
NITRO_PATH="/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/nitro_sense"
if [ -d "$NITRO_PATH" ]; then
    echo "  ✓ Driver paths found: $NITRO_PATH"
else
    echo "  ⚠ Warning: Driver paths not found yet. This may take a moment."
    echo "  Please check again after a few seconds."
fi

echo ""
echo "Step 6: Restarting DAMX daemon..."
systemctl restart damx-daemon.service
if [ $? -eq 0 ]; then
    echo "  ✓ DAMX daemon restarted successfully"
else
    echo "  ✗ Failed to restart daemon. Please check manually:"
    echo "    sudo systemctl restart damx-daemon.service"
fi

echo ""
echo "=========================================="
echo "Fix completed!"
echo "=========================================="
echo ""
echo "Please check DAMX GUI. Your laptop should now be detected as:"
echo "  - Laptop Type: NITRO"
echo "  - Model: AN515-43"
echo ""
echo "If you still see UNKNOWN, try:"
echo "  1. Restart your laptop"
echo "  2. Check logs: tail -f /var/log/DAMX_Daemon_Log.log"
echo ""
echo "The driver will now automatically load on boot with the correct parameters."

