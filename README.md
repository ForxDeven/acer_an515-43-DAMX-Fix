# DAMX Fix Files for Acer Nitro 5 AN515-43

## Problem Summary

### Main Issues (Fixed ✓)
- ✅ Laptop type shows as UNKNOWN → **FIXED**
- ✅ Fan speeds show 0 RPM → **FIXED**
- ✅ "Daemon not connected" error → **FIXED**
- ✅ Driver loaded but nitro_v4 parameter not set → **FIXED**

### Remaining Issue
- ⚠️ CPU temperature shows 0°C → **See CPU Temperature Fix below**

## Quick Fix (Recommended)

Run this script to properly load the driver:

```bash
sudo bash /home/ali/DAMX-Fix/fix_driver_load.sh
```

This will:
1. Check current driver status
2. Reload driver with nitro_v4=1 parameter
3. Create modprobe config for persistence
4. Restart DAMX daemon
5. Verify everything is working

## CPU Temperature Fix (If Not Showing)

If CPU temperature shows 0°C or blank, you have two options:

### Option 1: Install lm-sensors (Recommended - Most Reliable)

```bash
sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_reading.sh
```

This installs `lm-sensors` which DAMX uses as a fallback to read CPU temperature. **This is the best solution.**

### Option 2: Try Direct Workaround

```bash
sudo bash /home/ali/DAMX-Fix/fix_cpu_temp_complete.sh
```

This tries multiple symlink approaches (may not persist across reboots).

See `FINAL_CPU_TEMP_FIX.md` for detailed explanation of why it's not showing.

## Files in This Folder

- `fix_driver_load.sh` - **Main driver fix script** (fixes UNKNOWN laptop type)
- `fix_cpu_temp_reading.sh` - **CPU temperature fix** (if temp shows 0°C)
- `fix_cpu_temp.sh` - Diagnostic script for CPU temperature sensors
- `CPU_TEMP_FIX.md` - Detailed CPU temperature fix guide
- `fix_damx_an515_43.sh` - Original fix script
- `README_FIX.md` - Detailed troubleshooting guide
- `FIX_SUMMARY.md` - Summary of issues and fixes
- `KERNEL_MISMATCH_FIX.md` - Kernel version mismatch explanation
- `QUICK_START.md` - Quick reference guide
- `verify_fix.sh` - Script to verify if fix worked

## If Fix Doesn't Work

If the driver still doesn't work, you may need to rebuild it for your current kernel:

```bash
curl -fsSL https://raw.githubusercontent.com/PXDiv/Div-Acer-Manager-Max/refs/heads/main/scripts/remoteSetup.sh -o /tmp/setup.sh && sudo bash /tmp/setup.sh
```

Then choose option 4 (Reinstall/Update)

