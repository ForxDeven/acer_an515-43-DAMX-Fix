# DAMX Compatibility Fix for Acer Nitro 5 AN515-43

## Issue Summary

This document details the issues encountered with DAMX on **Acer Nitro 5 AN515-43** and the fixes applied. These issues may affect other similar Acer Nitro models.

## System Information

- **Laptop Model**: Acer Nitro 5 AN515-43
- **Distribution**: Fedora 43 KDE
- **Kernel**: 6.17.9-300.fc43.x86_64
- **DAMX Version**: v0.9.1
- **Daemon Version**: v0.4.6

## Issues Identified

### ✅ Issue 1: Laptop Type Detected as UNKNOWN

**Symptoms:**
- DAMX GUI shows "Laptop Type: UNKNOWN" in System Settings
- All features unavailable
- Base path empty
- Fan speeds show 0 RPM

**Root Cause:**
- The `linuwu_sense` driver module is loaded but without the `nitro_v4=1` parameter
- Driver paths (`/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/nitro_sense`) don't exist
- Daemon can't detect laptop type because driver isn't configured correctly

**Solution:**
Load the driver with the `nitro_v4` parameter:
```bash
sudo modprobe linuwu_sense nitro_v4=1
```

Create persistent configuration:
```bash
echo "options linuwu_sense nitro_v4=1" | sudo tee /etc/modprobe.d/linuwu-sense.conf
```

Then restart the daemon:
```bash
sudo systemctl restart damx-daemon.service
```

**Status**: ✅ Fixed

---

### ✅ Issue 2: Kernel Version Mismatch

**Symptoms:**
- Driver module exists for older kernel version (6.17.8)
- Current kernel is newer (6.17.9)
- Driver may fail to load or work incorrectly

**Root Cause:**
- Kernel was updated but DAMX driver wasn't rebuilt for new kernel version
- Driver module located at: `/usr/lib/modules/6.17.8-300.fc43.x86_64/kernel/drivers/platform/x86/linuwu_sense.ko`
- Current kernel: `6.17.9-300.fc43.x86_64`

**Solution:**
Either:
1. Reinstall DAMX to rebuild driver for current kernel
2. Or load the driver from the older kernel version (may work if kernel ABI is compatible)

**Status**: ✅ Workaround Applied

---

### ⚠️ Issue 3: CPU Temperature Not Displayed

**Symptoms:**
- CPU temperature shows 0°C or blank in DAMX Dashboard
- All other sensors work correctly (GPU temp, fan speeds, etc.)

**Root Cause:**
- CPU temperature sensor exists at: `/sys/class/hwmon/hwmon4/temp1_input` (k10temp - AMD CPU sensor)
- DAMX GUI detection logic:
  1. Checks hwmon6 for >3 temp files (hwmon6 has exactly 3, so fails)
  2. Checks hardcoded fallback paths that don't include hwmon4
  3. Falls back to `sensors` command (lm-sensors not installed)

**Analysis:**
```bash
# CPU sensor location
/sys/class/hwmon/hwmon4/temp1_input (k10temp)

# DAMX checks (in order):
1. /sys/class/hwmon/hwmon6/temp*_input (>3 files needed, only 3 exist) ❌
2. /sys/class/hwmon/hwmon1/temp1_input (doesn't exist) ❌
3. /sys/class/thermal/thermal_zone0/temp (doesn't exist) ❌
4. sensors command (lm-sensors not installed) ❌
```

**Workaround:**
Install `lm-sensors` which DAMX uses as fallback:
```bash
sudo dnf install lm_sensors
sudo sensors-detect --auto
```

**Recommended Fix for Developers:**
Add k10temp (hwmon4) to the fallback paths in `Dashboard.axaml.cs`:

```csharp
string[] possibleCpuTempPaths =
{
    "/sys/class/hwmon/hwmon1/temp1_input",
    "/sys/class/hwmon/hwmon4/temp1_input",  // ADD THIS: k10temp (AMD CPU)
    "/sys/class/thermal/thermal_zone0/temp",
    "/sys/devices/platform/coretemp.0/hwmon/hwmon1/temp1_input"
};
```

Or improve detection to search all hwmon devices for CPU temperature sensors by checking device names (k10temp, coretemp, etc.).

**Status**: ⚠️ Workaround Available (Requires lm-sensors installation)

---

## Compatibility Notes

### Similar Models

Based on the compatibility list, AN515-43 is similar to:
- AN515-44 (requires `nitro_v4` parameter)
- AN515-47 (requires `nitro_v4` parameter)
- AN515-58 (requires `nitro_v4` parameter for LCD Override)

**Recommendation**: Add AN515-43 to compatibility list with note that it requires `nitro_v4` parameter.

### Driver Parameters

AN515-43 requires the `nitro_v4=1` parameter to work correctly. This should be:
1. Automatically detected based on DMI information
2. Or added to the compatibility list with instructions

---

## Fix Scripts Created

All fix scripts are available in `/home/ali/DAMX-Fix/`:

1. `fix_driver_load.sh` - Main fix for UNKNOWN laptop type
2. `fix_cpu_temp_reading.sh` - CPU temperature fix (installs lm-sensors)
3. `fix_cpu_temp_complete.sh` - Comprehensive CPU temp workarounds
4. `verify_fix.sh` - Verification script

---

## Recommendations for Developers

### 1. Auto-detect `nitro_v4` Parameter

The daemon should automatically detect if `nitro_v4` parameter is needed based on laptop model or attempt to load driver with parameter if UNKNOWN is detected.

### 2. Improve CPU Temperature Detection

Current detection logic is too restrictive:
- hwmon6 check requires >3 files (should be >=3 or check for CPU-specific sensors)
- Missing common CPU sensor paths (k10temp, coretemp)
- Should search all hwmon devices for CPU sensors by device name

Suggested improvement:
```csharp
// Search all hwmon devices for CPU temperature sensors
string[] cpuSensorNames = { "k10temp", "coretemp", "k8temp", "zenpower" };
foreach (var hwmonDir in Directory.GetDirectories("/sys/class/hwmon"))
{
    var nameFile = Path.Combine(hwmonDir, "name");
    if (File.Exists(nameFile))
    {
        var sensorName = File.ReadAllText(nameFile).Trim();
        if (cpuSensorNames.Contains(sensorName))
        {
            // Found CPU sensor, use it
            var tempFiles = Directory.GetFiles(hwmonDir, "temp*_input");
            if (tempFiles.Length > 0)
            {
                _systemInfoPaths["cpu_temp"] = tempFiles[0];
                break;
            }
        }
    }
}
```

### 3. Add AN515-43 to Compatibility List

Add entry:
```
| AN515-43            | ✅ Supported (See Notes)  | Need to force parameters using Internals Manager (`nitro_v4`)|
```

### 4. Kernel Version Handling

When kernel is updated, provide clearer instructions or automatic detection for driver rebuild.

---

## Testing Performed

✅ Laptop type detection (after fix)
✅ Fan speed control
✅ GPU temperature reading
✅ Thermal profile switching
✅ Battery controls
✅ System settings
⚠️ CPU temperature (requires lm-sensors workaround)

---

## Additional Notes

- All fixes are persistent across reboots (modprobe config created)
- No security concerns identified
- Fixes are non-invasive (only modify driver loading, no code changes)

---

## Contact

If you need more information or have questions, feel free to ask. I'm happy to help test or provide additional details.

