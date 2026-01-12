# Quick Start Guide - Fix Your DAMX Issues

## What's Wrong?
- Laptop type shows as UNKNOWN
- Fan speeds show 0 RPM  
- CPU temperature shows 0°C
- **Root cause**: Kernel updated but driver wasn't rebuilt

## Quick Fix (Try This First)

Run this command:

```bash
sudo bash /home/ali/fix_damx_an515_43.sh
```

The script will:
1. Try to load the driver (even though kernel versions don't match)
2. Set up auto-loading on boot
3. Restart the daemon

**Wait for it to finish**, then check DAMX GUI.

## If That Doesn't Work

You'll need to reinstall DAMX to rebuild the driver for your current kernel:

```bash
curl -fsSL https://raw.githubusercontent.com/PXDiv/Div-Acer-Manager-Max/refs/heads/main/scripts/remoteSetup.sh -o /tmp/setup.sh && sudo bash /tmp/setup.sh
```

Choose **option 4** (Reinstall/Update)

## Check If It Worked

1. Open DAMX GUI
2. Go to "System Settings" 
3. Should show:
   - Laptop Type: **NITRO** (not UNKNOWN)
   - Model: **AN515-43**
4. Go to Dashboard
   - Should show real fan speeds
   - Should show real CPU temperature

## All Files Created

- `fix_damx_an515_43.sh` - The fix script
- `README_FIX.md` - Detailed instructions
- `FIX_SUMMARY.md` - Summary of fixes
- `KERNEL_MISMATCH_FIX.md` - Kernel version issue explained

---

**Ready? Run:** `sudo bash /home/ali/fix_damx_an515_43.sh`

