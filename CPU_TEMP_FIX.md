# CPU Temperature Not Showing - Fix Guide

## Problem
Everything in DAMX works except CPU temperature shows as 0°C or blank.

## Root Cause
Your CPU temperature sensor is at `/sys/class/hwmon/hwmon4/temp1_input` (k10temp - AMD CPU sensor), but DAMX GUI doesn't automatically detect this path.

## Solution Options

### Option 1: Install lm-sensors (Recommended - Easiest)

DAMX GUI has built-in fallback support for `lm-sensors`. This is the easiest fix:

```bash
sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_reading.sh
```

This will:
1. Install `lm-sensors` package
2. Run `sensors-detect` to configure your sensors
3. Test the sensors

Then:
- Close and reopen DAMX GUI
- CPU temperature should now appear

### Option 2: Manual Installation

If you prefer to do it manually:

```bash
# Install lm-sensors
sudo dnf install lm_sensors

# Configure sensors (press ENTER for all questions)
sudo sensors-detect --auto

# Test it works
sensors | grep -i cpu
```

Then restart DAMX GUI.

### Option 3: Verify Sensor Path

Check if the sensor is accessible:

```bash
# Read CPU temperature directly
cat /sys/class/hwmon/hwmon4/temp1_input
# This gives temperature in millidegrees (e.g., 85000 = 85°C)
```

## Why This Happens

DAMX GUI looks for CPU temperature in this order:
1. **hwmon6/acer paths** (for Acer-specific sensors)
2. **Hardcoded fallback paths** (hwmon1, thermal_zone0, etc.)
3. **lm-sensors command** (fallback if file paths not found)

Your CPU sensor is at **hwmon4 (k10temp)**, which isn't in the hardcoded list. The `lm-sensors` fallback will work because it queries all sensors.

## Verification

After installing lm-sensors, verify it works:

```bash
sensors
```

You should see output like:
```
k10temp-pci-00c3
Adapter: PCI adapter
Tctl:         +85.0°C
```

## Still Not Working?

1. **Check sensors are detected:**
   ```bash
   sensors-detect
   sensors
   ```

2. **Restart your laptop** (sometimes needed for sensors to initialize)

3. **Check DAMX GUI logs:**
   - Look for errors about CPU temperature in the terminal where you launched DAMX

4. **Create a symlink workaround:**
   ```bash
   sudo ln -sf /sys/class/hwmon/hwmon4/temp1_input /sys/class/hwmon/hwmon1/temp1_input
   ```
   (This makes DAMX find it at hwmon1, which it checks)

## Technical Details

- **CPU Sensor:** `/sys/class/hwmon/hwmon4/temp1_input` (k10temp)
- **Current Temperature:** ~85°C (85000 millidegrees)
- **DAMX Detection:** Missing k10temp in hardcoded paths
- **Workaround:** Use lm-sensors fallback mechanism

