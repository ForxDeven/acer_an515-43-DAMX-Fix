#!/bin/bash
# Fix script to properly load the linuwu_sense driver with nitro_v4 parameter
# This addresses the "Daemon not connected" and "UNKNOWN" laptop type issues

set +e

echo "=========================================="
echo "DAMX Driver Fix - AN515-43"
echo "=========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo "ERROR: Please run this script with sudo:"
    echo "  sudo bash /home/ali/DAMX-Fix/fix_driver_load.sh"
    exit 1
fi

echo "Step 1: Checking current driver status..."
if lsmod | grep -q "linuwu_sense"; then
    echo "  Driver is loaded. Checking parameters..."
    NITRO_V4=$(cat /sys/module/linuwu_sense/parameters/nitro_v4 2>/dev/null)
    if [ "$NITRO_V4" = "Y" ]; then
        echo "  ✓ nitro_v4 parameter is already set correctly"
    else
        echo "  ✗ nitro_v4 parameter is NOT set (current: $NITRO_V4)"
        echo "  Removing driver to reload with correct parameter..."
        modprobe -r linuwu_sense 2>/dev/null
        sleep 2
    fi
else
    echo "  Driver is not currently loaded"
fi

echo ""
echo "Step 2: Loading driver with nitro_v4=1 parameter..."

# Find the driver module
CURRENT_KERNEL=$(uname -r)
DRIVER_PATH="/usr/lib/modules/${CURRENT_KERNEL}/kernel/drivers/platform/x86/linuwu_sense.ko"

if [ ! -f "$DRIVER_PATH" ]; then
    echo "  Driver not found for kernel ${CURRENT_KERNEL}, searching..."
    DRIVER_PATH=$(find /usr/lib/modules -name "linuwu_sense.ko" 2>/dev/null | head -1)
    if [ -z "$DRIVER_PATH" ] || [ ! -f "$DRIVER_PATH" ]; then
        echo "  ✗ ERROR: Driver module not found!"
        echo "  Please reinstall DAMX to rebuild the driver."
        exit 1
    fi
    DRIVER_KERNEL=$(echo "$DRIVER_PATH" | cut -d'/' -f5)
    echo "  Found driver for kernel: ${DRIVER_KERNEL}"
fi

# Try loading with modprobe first
echo "  Attempting to load with modprobe nitro_v4=1..."
modprobe linuwu_sense nitro_v4=1 2>&1

# Check if it worked
sleep 2
if lsmod | grep -q "linuwu_sense"; then
    NITRO_V4=$(cat /sys/module/linuwu_sense/parameters/nitro_v4 2>/dev/null)
    if [ "$NITRO_V4" = "Y" ]; then
        echo "  ✓ Driver loaded successfully with nitro_v4=1"
    else
        echo "  ✗ Driver loaded but nitro_v4 is still $NITRO_V4"
        echo "  Trying direct insmod..."
        modprobe -r linuwu_sense 2>/dev/null
        sleep 1
        insmod "$DRIVER_PATH" nitro_v4=1 2>&1
        sleep 2
        if lsmod | grep -q "linuwu_sense"; then
            NITRO_V4=$(cat /sys/module/linuwu_sense/parameters/nitro_v4 2>/dev/null)
            if [ "$NITRO_V4" = "Y" ]; then
                echo "  ✓ Driver loaded successfully with nitro_v4=1 via insmod"
            else
                echo "  ✗ WARNING: Parameter may not be setting correctly"
                echo "  This might be a kernel compatibility issue"
            fi
        fi
    fi
else
    echo "  ✗ Failed to load driver"
    echo "  Trying direct insmod..."
    insmod "$DRIVER_PATH" nitro_v4=1 2>&1
    if [ $? -eq 0 ]; then
        echo "  ✓ Driver loaded via insmod"
    else
        echo "  ✗ ERROR: Failed to load driver"
        echo "  The driver may need to be rebuilt for kernel ${CURRENT_KERNEL}"
        exit 1
    fi
fi

echo ""
echo "Step 3: Creating modprobe configuration for persistence..."
MODPROBE_CONFIG="/etc/modprobe.d/linuwu-sense.conf"
mkdir -p /etc/modprobe.d
cat > "$MODPROBE_CONFIG" << 'EOF'
# DAMX Configuration for Acer Nitro 5 AN515-43
# Automatically load linuwu_sense with nitro_v4 parameter
options linuwu_sense nitro_v4=1
EOF
echo "  ✓ Created $MODPROBE_CONFIG"

echo ""
echo "Step 4: Waiting for driver to initialize and create paths..."
sleep 5

echo ""
echo "Step 5: Verifying driver paths..."
NITRO_PATH="/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/nitro_sense"
PREDATOR_PATH="/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/predator_sense"

if [ -d "$NITRO_PATH" ]; then
    echo "  ✓ Nitro path found: $NITRO_PATH"
    LAPTOP_TYPE="NITRO"
elif [ -d "$PREDATOR_PATH" ]; then
    echo "  ✓ Predator path found: $PREDATOR_PATH"
    LAPTOP_TYPE="PREDATOR"
else
    echo "  ⚠ Warning: Driver paths not found yet"
    echo "  This might take a moment or require a reboot"
    LAPTOP_TYPE="UNKNOWN"
fi

echo ""
echo "Step 6: Restarting DAMX daemon..."
systemctl restart damx-daemon.service
sleep 3

if systemctl is-active --quiet damx-daemon.service; then
    echo "  ✓ DAMX daemon restarted successfully"
else
    echo "  ✗ Daemon may have issues starting"
fi

echo ""
echo "Step 7: Checking socket connection..."
if [ -S "/var/run/DAMX.sock" ]; then
    SOCKET_PERMS=$(stat -c "%a %U:%G" /var/run/DAMX.sock)
    echo "  ✓ Socket exists: /var/run/DAMX.sock"
    echo "  Permissions: $SOCKET_PERMS"
else
    echo "  ⚠ Socket not found yet (daemon may still be initializing)"
fi

echo ""
echo "=========================================="
echo "Fix completed!"
echo "=========================================="
echo ""
echo "Summary:"
echo "  - Driver loaded: $(lsmod | grep -q linuwu_sense && echo 'Yes' || echo 'No')"
echo "  - nitro_v4 parameter: $(cat /sys/module/linuwu_sense/parameters/nitro_v4 2>/dev/null || echo 'N/A')"
echo "  - Laptop type detected: $LAPTOP_TYPE"
echo ""
echo "Next steps:"
echo "  1. Close and reopen DAMX GUI"
echo "  2. Check System Settings - should show '$LAPTOP_TYPE'"
echo "  3. If still UNKNOWN, try rebooting your laptop"
echo ""

