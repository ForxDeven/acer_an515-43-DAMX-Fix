# DAMX Fix Documentation for Acer Nitro 5 AN515-43

## 📋 Table of Contents

1. [Overview](#overview)
2. [Issues and Fixes](#issues-and-fixes)
3. [Installation Instructions](#installation-instructions)
4. [For Developers](#for-developers)
5. [Files Included](#files-included)

---

## Overview

This repository contains documentation and fix scripts for running **Div Acer Manager MAX (DAMX)** on **Acer Nitro 5 AN515-43** with Fedora 43 KDE.

### System Information

- **Laptop**: Acer Nitro 5 AN515-43
- **OS**: Fedora 43 KDE
- **Kernel**: 6.17.9-300.fc43.x86_64
- **DAMX Version**: v0.9.1
- **Daemon Version**: v0.4.6

### Issues Resolved

✅ Laptop type detected as UNKNOWN  
✅ Fan speeds showing 0 RPM  
✅ Daemon connection issues  
⚠️ CPU temperature not displaying (workaround provided)

---

## Issues and Fixes

### Issue 1: UNKNOWN Laptop Type ✅ FIXED

**Problem**: DAMX shows "Laptop Type: UNKNOWN" and all features are unavailable.

**Cause**: Driver loaded without `nitro_v4` parameter.

**Fix**: Load driver with correct parameter and create persistent configuration.

**Script**: `fix_driver_load.sh`

---

### Issue 2: CPU Temperature Not Displaying ⚠️ WORKAROUND AVAILABLE

**Problem**: CPU temperature shows 0°C or blank in Dashboard.

**Cause**: DAMX doesn't check the k10temp sensor path (`/sys/class/hwmon/hwmon4/temp1_input`).

**Workaround**: Install `lm-sensors` which DAMX uses as fallback.

**Script**: `fix_cpu_temp_reading.sh`

**For Developers**: See `DEVELOPER_FIX_SUGGESTIONS.md` for code-level improvements.

---

## Installation Instructions

### Quick Fix (Recommended)

1. **Fix driver issues** (UNKNOWN laptop type, fan speeds):
   ```bash
   sudo bash /path/to/DAMX-Fix/fix_driver_load.sh
   ```

2. **Fix CPU temperature** (optional):
   ```bash
   sudo bash /path/to/DAMX-Fix/fix_cpu_temp_reading.sh
   ```

3. **Restart DAMX GUI**:
   - Close DAMX completely
   - Reopen DAMX
   - Check System Settings - should show "NITRO" instead of "UNKNOWN"

### Manual Fix

If scripts don't work, follow manual steps in `GITHUB_ISSUE_REPORT.md`.

---

## For Developers

### Code Improvements Suggested

See `DEVELOPER_FIX_SUGGESTIONS.md` for detailed code-level suggestions:

1. **Improved CPU Temperature Detection**
   - Add k10temp (AMD CPU) support
   - Search all hwmon devices by device name
   - Change `>3` to `>=3` for hwmon6 check

2. **Auto-detect Driver Parameters**
   - Detect models that need `nitro_v4` parameter
   - Auto-try parameters when UNKNOWN detected

3. **Better Error Messages**
   - Model-specific guidance
   - Clear troubleshooting steps

4. **Add AN515-43 to Compatibility List**

### Pull Request Suggestions

Consider these improvements:

- [ ] Add k10temp to CPU temperature detection paths
- [ ] Auto-detect `nitro_v4` parameter for AN515-xx models
- [ ] Improve error messages for UNKNOWN laptop type
- [ ] Add AN515-43 to compatibility list
- [ ] Search hwmon devices by name instead of hardcoded paths

---

## Files Included

### Documentation

- **`GITHUB_ISSUE_REPORT.md`** - Detailed issue report with all problems and solutions
- **`DEVELOPER_FIX_SUGGESTIONS.md`** - Code-level improvements for developers
- **`README_FOR_GITHUB.md`** - This file
- **`FINAL_CPU_TEMP_FIX.md`** - CPU temperature issue explained

### Fix Scripts

- **`fix_driver_load.sh`** - Main fix for UNKNOWN laptop type
- **`fix_cpu_temp_reading.sh`** - CPU temperature fix (installs lm-sensors)
- **`fix_cpu_temp_complete.sh`** - Comprehensive CPU temp workarounds
- **`fix_cpu_temp_direct.sh`** - Direct symlink approach
- **`verify_fix.sh`** - Verification script

### Reference

- **`README.md`** - Local reference guide
- **`CPU_TEMP_FIX.md`** - CPU temperature troubleshooting
- **`CPU_TEMP_WORKAROUND.md`** - Alternative approaches

---

## Compatibility

### Similar Models

Based on testing, these models likely have similar issues:

- **AN515-43** (this model) - Requires `nitro_v4` parameter
- **AN515-44** - Already in compatibility list, requires `nitro_v4`
- **AN515-47** - Already in compatibility list, requires `nitro_v4`
- **AN515-58** - Already in compatibility list, requires `nitro_v4` for LCD Override

### Recommendation

Add AN515-43 to the compatibility list with note that it requires `nitro_v4` parameter, similar to AN515-44/47/58.

---

## Testing Results

✅ **Working Features:**
- Laptop type detection (after fix)
- Fan speed control
- GPU temperature reading
- Thermal profile switching
- Battery controls
- System settings
- All DAMX features except CPU temperature

⚠️ **Partial:**
- CPU temperature (requires lm-sensors workaround)

---

## Contributing

If you have AN515-43 or similar model:

1. Test the fixes
2. Report any additional issues
3. Verify CPU temperature fix works
4. Share your experience

---

## Acknowledgments

- **DAMX Project**: [https://github.com/PXDiv/Div-Acer-Manager-Max](https://github.com/PXDiv/Div-Acer-Manager-Max)
- **Linuwu Sense Drivers**: For enabling hardware access on Acer laptops

---

## License

This documentation is provided as-is to help the DAMX community. All fixes are non-invasive and safe to apply.

---

## Contact

For questions or improvements to this documentation, please open an issue or discussion in the DAMX repository.

---

**Last Updated**: 2025-12-04  
**DAMX Version**: v0.9.1  
**Status**: ✅ All critical issues resolved, CPU temp workaround available

