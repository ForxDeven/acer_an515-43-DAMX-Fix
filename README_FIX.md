# Fix for Acer Nitro 5 AN515-43 with DAMX

## Problem
- Laptop type shows as UNKNOWN
- Fan speeds show 0 RPM
- CPU temperature shows 0°C
- Driver module is installed but not loaded

## Solution
Your AN515-43 model requires the `nitro_v4` parameter to work correctly with DAMX, similar to AN515-44, AN515-47, and AN515-58 models.

## Quick Fix

Run the provided fix script:

```bash
sudo bash /home/ali/fix_damx_an515_43.sh
```

This script will:
1. Load the linuwu_sense driver with the `nitro_v4` parameter
2. Create a modprobe configuration to auto-load the driver on boot
3. Restart the DAMX daemon
4. Verify the driver paths

## Manual Fix (if script doesn't work)

1. **Load the driver with nitro_v4 parameter:**
   ```bash
   sudo modprobe linuwu_sense nitro_v4=1
   ```

2. **Create modprobe configuration for persistence:**
   ```bash
   sudo bash -c 'echo "options linuwu_sense nitro_v4=1" > /etc/modprobe.d/linuwu-sense.conf'
   ```

3. **Restart the daemon:**
   ```bash
   sudo systemctl restart damx-daemon.service
   ```

4. **Check if it worked:**
   ```bash
   ls -la /sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/nitro_sense/
   ```
   
   If this directory exists, the driver is loaded correctly!

5. **Restart your laptop** if the paths don't appear immediately.

## Verify Fix

After running the fix:
1. Open DAMX GUI
2. Go to "System Settings"
3. Check that "Laptop Type" shows "NITRO" instead of "UNKNOWN"
4. Check the Dashboard - fan speeds and temperatures should now display correctly

## Troubleshooting

If you still see UNKNOWN after the fix:

1. **Check if driver is loaded:**
   ```bash
   lsmod | grep linuwu_sense
   ```

2. **Check driver logs:**
   ```bash
   sudo dmesg | grep -i "linuwu\|acer\|nitro" | tail -20
   ```

3. **Check daemon logs:**
   ```bash
   sudo tail -50 /var/log/DAMX_Daemon_Log.log
   ```

4. **Try reloading the driver:**
   ```bash
   sudo modprobe -r linuwu_sense
   sudo modprobe linuwu_sense nitro_v4=1
   sudo systemctl restart damx-daemon.service
   ```

## Compatibility

AN515-43 has been added to the compatibility list and requires the `nitro_v4` parameter, just like AN515-44 and AN515-47 models.

## Notes

- The driver module is located at: `/usr/lib/modules/$(uname -r)/kernel/drivers/platform/x86/linuwu_sense.ko`
- The modprobe config will ensure the driver loads automatically on every boot
- All features should work once the driver is loaded correctly with the nitro_v4 parameter

