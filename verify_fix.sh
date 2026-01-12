#!/bin/bash
# Quick verification script to check if DAMX fix is working

echo "=========================================="
echo "DAMX Fix Verification"
echo "=========================================="
echo ""

echo "1. Checking if driver is loaded..."
if lsmod | grep -q "linuwu_sense"; then
    echo "   ✓ Driver is loaded"
    lsmod | grep linuwu_sense
else
    echo "   ✗ Driver is NOT loaded"
    echo "   Run: sudo bash /home/ali/fix_damx_an515_43.sh"
    exit 1
fi

echo ""
echo "2. Checking driver paths..."
NITRO_PATH="/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/nitro_sense"
if [ -d "$NITRO_PATH" ]; then
    echo "   ✓ Driver paths exist"
    echo "   Path: $NITRO_PATH"
else
    echo "   ✗ Driver paths not found"
    echo "   Path should exist: $NITRO_PATH"
fi

echo ""
echo "3. Checking daemon status..."
if systemctl is-active --quiet damx-daemon.service; then
    echo "   ✓ Daemon is running"
else
    echo "   ✗ Daemon is not running"
    echo "   Run: sudo systemctl restart damx-daemon.service"
fi

echo ""
echo "4. Checking modprobe config..."
if [ -f "/etc/modprobe.d/linuwu-sense.conf" ]; then
    echo "   ✓ Modprobe config exists"
    echo "   Contents:"
    cat /etc/modprobe.d/linuwu-sense.conf | sed 's/^/      /'
else
    echo "   ⚠ Modprobe config not found (driver won't auto-load on boot)"
fi

echo ""
echo "=========================================="
echo "Verification complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "  1. Open DAMX GUI"
echo "  2. Check System Settings - should show 'NITRO' as laptop type"
echo "  3. Check Dashboard - fan speeds and temps should be visible"
echo ""
echo "If everything looks good, you can reboot to verify persistence."

