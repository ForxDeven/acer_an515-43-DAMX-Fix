#!/bin/bash
# Quick fix to verify CPU temperature sensor is accessible
# This helps diagnose why DAMX GUI can't read CPU temperature

echo "=========================================="
echo "CPU Temperature Sensor Check"
echo "=========================================="
echo ""

echo "Step 1: Checking available temperature sensors..."
echo ""

# Find all hwmon devices with temperature sensors
for hwmon in /sys/class/hwmon/hwmon*/name; do
    if [ -f "$hwmon" ]; then
        NAME=$(cat "$hwmon")
        DIR=$(dirname "$hwmon")
        echo "Found: $NAME ($(basename $DIR))"
        
        # List all temp sensors
        for temp in "$DIR"/temp*_input; do
            if [ -f "$temp" ]; then
                VALUE=$(cat "$temp")
                TEMP_C=$((VALUE / 1000))
                LABEL_FILE="${temp/_input/_label}"
                if [ -f "$LABEL_FILE" ]; then
                    LABEL=$(cat "$LABEL_FILE")
                    echo "  → $LABEL: ${TEMP_C}°C ($(basename $temp))"
                else
                    echo "  → Temperature: ${TEMP_C}°C ($(basename $temp))"
                fi
            fi
        done
        echo ""
    fi
done

echo "Step 2: Checking CPU-specific sensors..."
echo ""

# Check k10temp (AMD CPU)
if [ -f "/sys/class/hwmon/hwmon4/name" ]; then
    NAME=$(cat /sys/class/hwmon/hwmon4/name)
    if [ "$NAME" = "k10temp" ]; then
        echo "✓ Found k10temp (AMD CPU temperature sensor)"
        if [ -f "/sys/class/hwmon/hwmon4/temp1_input" ]; then
            VALUE=$(cat /sys/class/hwmon/hwmon4/temp1_input)
            TEMP_C=$((VALUE / 1000))
            echo "  Temperature: ${TEMP_C}°C"
            echo "  Path: /sys/class/hwmon/hwmon4/temp1_input"
            echo ""
            echo "This is the CPU temperature sensor that DAMX should use!"
        fi
    fi
fi

echo ""
echo "Step 3: Creating symlink workaround (if needed)..."
echo ""

# Create a symlink that DAMX might find more easily
SYMLINK_TARGET="/tmp/cpu_temp_input"
if [ -f "/sys/class/hwmon/hwmon4/temp1_input" ]; then
    ln -sf /sys/class/hwmon/hwmon4/temp1_input "$SYMLINK_TARGET"
    echo "✓ Created symlink: $SYMLINK_TARGET → /sys/class/hwmon/hwmon4/temp1_input"
    echo "  (This may help DAMX find the sensor, but the real fix needs code changes)"
else
    echo "✗ Cannot create symlink - k10temp sensor not found"
fi

echo ""
echo "=========================================="
echo "Summary"
echo "=========================================="
echo ""
echo "The CPU temperature sensor is at:"
echo "  /sys/class/hwmon/hwmon4/temp1_input (k10temp)"
echo ""
echo "DAMX GUI may not be detecting this path correctly."
echo "The GUI code needs to be updated to check for k10temp."
echo ""
echo "Workaround options:"
echo "  1. Install and configure lm-sensors:"
echo "     sudo dnf install lm_sensors"
echo "     sudo sensors-detect"
echo "  2. Wait for DAMX update that fixes k10temp detection"
echo "  3. Check if DAMX GUI has a setting to specify CPU temp path"

