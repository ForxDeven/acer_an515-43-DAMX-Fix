# DAMX Fix for Acer Nitro 5 AN515-43 (No Battery / I/O Error Fix)

## Overview
This repository contains a patched version of the `linuwu_sense` driver and the DAMX daemon, specifically tuned for the **Acer Nitro 5 AN515-43** running on modern kernels (Fedora 6.18+).

It addresses the critical **"Input/output error"** caused when the laptop's internal battery is disconnected/missing.

## The Issue: "No Battery" Lock
On this specific model, the Embedded Controller (EC) disables the WMI Power Profile interface if the battery is not detected.
- **Symptom**: `cat /sys/firmware/acpi/platform_profile` returns `Input/output error`.
- **Consequence**: DAMX crashes or fails to load; fans cannot be controlled.

## The Fix: Driver Bypass
We patched the `linuwu_sense` driver to:
1.  **Bypass AC Checks**: Removed software logic that prevented profile switching when "Not on AC".
2.  **Fake Profile Reporting**: If the hardware returns an ACPI error (due to missing battery), the driver now catches it and reports `balanced` instead of failing.
    - *File Modified*: `driver_src/src/linuwu_sense.c`
3.  **Nuclear Configuration**: Uses `enable_all=1` to force generic Acer WMI capabilities.

## Contents
*   `driver_src/`: The patched source code for the kernel module.
*   `src/`: The DAMX Daemon and GUI source.
*   `rebuild_driver.sh`: A script to automatically compile and install the patched driver after a kernel update.

## Maintenance Guide

### After Kernel Updates
If you update your kernel (e.g., via `dnf update`), the driver will stop working. To fix it:
1.  Open a terminal in this folder.
2.  Run:
    ```bash
    sudo bash rebuild_driver.sh
    ```
3.  Reboot (or just wait for the reload).

### Verifying the Fix
Run this command:
```bash
cat /sys/firmware/acpi/platform_profile
```
- **Success**: Returns `balanced` (even if battery is missing).
- **Failure**: Returns `Input/output error` (means patch is effectively gone or hardware is completely dead).

### Fan Control
Fan control is independent of the profile lock. Even if the profile is stuck on "balanced", the `rebuild_driver.sh` ensures the driver is loaded so DAMX can see and control the fans.
