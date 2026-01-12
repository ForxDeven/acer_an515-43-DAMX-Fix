# CPU Temperature Workaround - Why It's Not Showing

## The Problem

DAMX GUI checks for CPU temperature in this order:

1. **hwmon6/acer** with **>3** temp files → Averages them
   - Your hwmon6 has **exactly 3** files (needs >3)
   - So this check fails ❌

2. **Fallback paths** (hardcoded):
   - `/sys/class/hwmon/hwmon1/temp1_input`
   - `/sys/class/thermal/thermal_zone0/temp`
   - `/sys/devices/platform/coretemp.0/hwmon/hwmon1/temp1_input`
   - None of these point to k10temp ❌

3. **lm-sensors command** (fallback):
   - Not installed on your system ❌

## Your Actual CPU Sensor

- **Location**: `/sys/class/hwmon/hwmon4/temp1_input` (k10temp)
- **Current temp**: ~79°C
- **Not checked** by DAMX ❌

## Solutions

### Option 1: Install lm-sensors (Recommended)

```bash
sudo dnf install lm_sensors
sudo sensors-detect --auto
```

Then DAMX will use the `sensors` command as fallback.

### Option 2: Create Symlink Workaround

Make hwmon6 have 4 temp files so DAMX uses it:

```bash
sudo ln -sf /sys/class/hwmon/hwmon4/temp1_input /sys/class/hwmon/hwmon6/temp4_input
```

This makes DAMX detect hwmon6 as having 4 temp files and average them (including your CPU temp).

### Option 3: Create thermal_zone0 Symlink

Point thermal_zone0 to your CPU sensor:

```bash
sudo ln -sf /sys/class/hwmon/hwmon4/temp1_input /sys/class/thermal/thermal_zone0/temp
```

### Option 4: Patch DAMX Code (Advanced)

Add hwmon4 (k10temp) to the fallback paths in the GUI code.

## Quick Fix Script

Run this to try all workarounds:

```bash
sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_direct.sh
```

