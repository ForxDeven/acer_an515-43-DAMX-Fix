# Developer Suggestions for DAMX Improvements

## Overview

This document contains code-level suggestions to improve DAMX based on issues encountered with Acer Nitro 5 AN515-43. These improvements would help other users with similar hardware.

---

## 1. Improved CPU Temperature Detection

### Current Issue

The CPU temperature detection in `Dashboard.axaml.cs` has limitations:

1. Requires hwmon6 to have **>3** temp files (should be **>=3**)
2. Hardcoded fallback paths don't include common CPU sensors (k10temp, coretemp, etc.)
3. Doesn't search all hwmon devices for CPU-specific sensors

### Location

File: `DivAcerManagerMax/Dashboard.axaml.cs`
Method: `FindSystemInfoPaths()` (around line 930-975)

### Suggested Improvement

Replace the current CPU temperature detection with a more robust approach:

```csharp
private void FindCpuTemperaturePath()
{
    try
    {
        // Method 1: Search for CPU-specific sensor devices by name
        string[] cpuSensorNames = { "k10temp", "coretemp", "k8temp", "zenpower", "amd_energy" };
        
        foreach (var hwmonDir in Directory.GetDirectories("/sys/class/hwmon"))
        {
            var nameFile = Path.Combine(hwmonDir, "name");
            if (File.Exists(nameFile))
            {
                var sensorName = File.ReadAllText(nameFile).Trim().ToLower();
                if (cpuSensorNames.Any(name => sensorName.Contains(name)))
                {
                    // Found CPU sensor device
                    var tempFiles = Directory.GetFiles(hwmonDir, "temp*_input");
                    
                    // For sensors with multiple temps (like k10temp), prefer Tctl
                    foreach (var tempFile in tempFiles)
                    {
                        var labelFile = tempFile.Replace("_input", "_label");
                        if (File.Exists(labelFile))
                        {
                            var label = File.ReadAllText(labelFile).Trim().ToLower();
                            if (label.Contains("tctl") || label.Contains("package") || 
                                label.Contains("cpu") || label == sensorName.ToLower())
                            {
                                _systemInfoPaths["cpu_temp"] = tempFile;
                                Console.WriteLine($"Found CPU temperature at {tempFile} (device: {sensorName})");
                                return;
                            }
                        }
                    }
                    
                    // If no label match, use first temp file
                    if (tempFiles.Length > 0)
                    {
                        _systemInfoPaths["cpu_temp"] = tempFiles[0];
                        Console.WriteLine($"Found CPU temperature at {tempFiles[0]} (device: {sensorName})");
                        return;
                    }
                }
            }
        }
        
        // Method 2: Check hwmon6/acer for multiple temp files (>=3 instead of >3)
        string[] hwmonPaths = {
            "/sys/class/hwmon/hwmon5", "/sys/class/hwmon/hwmon6", 
            "/sys/class/hwmon/hwmon7", "/sys/class/hwmon/hwmon8"
        };
        
        foreach (var hwmonPath in hwmonPaths)
        {
            if (Directory.Exists(hwmonPath))
            {
                var tempFiles = Directory.GetFiles(hwmonPath, "temp*_input");
                // Changed from >3 to >=3
                if (tempFiles.Length >= 3)
                {
                    _systemInfoPaths["cpu_temp_files"] = string.Join(",", tempFiles);
                    Console.WriteLine($"Found CPU temps at {hwmonPath} ({tempFiles.Length} sensors)");
                    return;
                }
            }
        }
        
        // Method 3: Fallback to standard paths (including k10temp location)
        string[] possibleCpuTempPaths = {
            "/sys/class/hwmon/hwmon1/temp1_input",
            "/sys/class/hwmon/hwmon4/temp1_input",  // ADD: k10temp common location
            "/sys/class/hwmon/hwmon3/temp1_input",  // ADD: coretemp common location
            "/sys/class/thermal/thermal_zone0/temp",
            "/sys/devices/platform/coretemp.0/hwmon/hwmon*/temp1_input",
            "/sys/devices/platform/k10temp.*/hwmon/hwmon*/temp1_input"  // ADD: k10temp device path
        };
        
        foreach (var pathPattern in possibleCpuTempPaths)
        {
            if (pathPattern.Contains("*"))
            {
                // Handle wildcard paths
                var dirPattern = Path.GetDirectoryName(pathPattern);
                var filePattern = Path.GetFileName(pathPattern);
                
                if (Directory.Exists(Path.GetDirectoryName(dirPattern ?? string.Empty)))
                {
                    var matchingDirs = Directory.GetDirectories(Path.GetDirectoryName(dirPattern ?? string.Empty), 
                        Path.GetFileName(dirPattern ?? string.Empty));
                    
                    foreach (var dir in matchingDirs)
                    {
                        var files = Directory.GetFiles(dir, filePattern);
                        if (files.Length > 0)
                        {
                            _systemInfoPaths["cpu_temp"] = files[0];
                            Console.WriteLine($"Found CPU temperature at {files[0]}");
                            return;
                        }
                    }
                }
            }
            else
            {
                if (File.Exists(pathPattern))
                {
                    _systemInfoPaths["cpu_temp"] = pathPattern;
                    Console.WriteLine($"Found CPU temperature at {pathPattern}");
                    return;
                }
            }
        }
        
        // Method 4: lm-sensors fallback (existing code is fine)
        // ... existing sensors command fallback ...
    }
    catch (Exception ex)
    {
        Console.WriteLine($"Error finding CPU temperature path: {ex.Message}");
    }
}
```

### Benefits

- Detects k10temp (AMD CPU sensors) automatically
- Works with coretemp (Intel CPU sensors)
- More flexible detection (>=3 instead of >3)
- Searches by device name, not just hardcoded paths
- Better logging for debugging

---

## 2. Auto-detect Driver Parameters

### Current Issue

When laptop type is detected as UNKNOWN, the daemon gives up after 20 restart attempts. For models like AN515-43, AN515-44, AN515-47 that require `nitro_v4` parameter, this could be auto-detected.

### Location

File: `DAMM-Daemon/DAMX-Daemon.py`
Method: `_detect_laptop_type()` and `__init__()`

### Suggested Improvement

Add DMI-based detection for known models that need specific parameters:

```python
def _detect_laptop_type(self) -> LaptopType:
    """Detect whether this is a Predator or Nitro laptop"""
    predator_path = "/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/predator_sense"
    nitro_path = "/sys/module/linuwu_sense/drivers/platform:acer-wmi/acer-wmi/nitro_sense"

    if os.path.exists(predator_path):
        return LaptopType.PREDATOR
    elif os.path.exists(nitro_path):
        return LaptopType.NITRO
    else:
        # If paths don't exist, try to detect from DMI and suggest parameter
        try:
            with open("/sys/class/dmi/id/product_name", "r") as f:
                product_name = f.read().strip()
            
            # Models that need nitro_v4 parameter
            nitro_v4_models = [
                "Nitro AN515-43", "Nitro AN515-44", "Nitro AN515-47",
                "Nitro AN515-58", "Nitro AN517-54"
            ]
            
            if any(model in product_name for model in nitro_v4_models):
                log.info(f"Detected model {product_name} - may need nitro_v4 parameter")
                # Could auto-try loading with parameter here
                
        except Exception as e:
            log.debug(f"Could not read DMI product name: {e}")
        
        return LaptopType.UNKNOWN
```

Or add a method to auto-try parameters when UNKNOWN is detected:

```python
def _try_auto_fix_unknown_laptop(self) -> bool:
    """Try to fix UNKNOWN laptop by attempting different driver parameters"""
    try:
        with open("/sys/class/dmi/id/product_name", "r") as f:
            product_name = f.read().strip()
        
        # Check if it's a known model that needs specific parameter
        if "AN515" in product_name or "AN517" in product_name:
            log.info(f"Detected Nitro model {product_name}, trying nitro_v4 parameter...")
            return self.set_modprobe_parameter("nitro_v4")
        elif "PHN" in product_name or "PH16" in product_name or "PH18" in product_name:
            log.info(f"Detected Predator model {product_name}, trying predator_v4 parameter...")
            return self.set_modprobe_parameter("predator_v4")
            
    except Exception as e:
        log.debug(f"Auto-fix attempt failed: {e}")
    
    return False
```

---

## 3. Add AN515-43 to Compatibility List

### Location

File: `Compatibility.md`

### Addition

Add this line after AN515-44:

```markdown
| AN515-43            | ✅ Supported <br> (See Notes)  | Need to force parameters <br> using Internals Manager (`nitro_v4`)|
```

---

## 4. Improve Error Messages

### Current Issue

When UNKNOWN is detected, users get minimal guidance. Better error messages would help.

### Location

File: `DAMM-Daemon/DAMX-Daemon.py`

### Suggested Improvement

```python
if self.laptop_type == LaptopType.UNKNOWN:
    log.warning("Unknown laptop type detected")
    log.info("Available troubleshooting steps:")
    log.info("1. Check if your model is in the compatibility list")
    log.info("2. Try using Internals Manager to force model parameters")
    log.info("3. Check driver logs: dmesg | grep -i linuwu")
    log.info("4. Verify driver is loaded: lsmod | grep linuwu_sense")
    
    # Try to provide model-specific guidance
    try:
        with open("/sys/class/dmi/id/product_name", "r") as f:
            product_name = f.read().strip()
            log.info(f"Detected model: {product_name}")
            
            if "AN515" in product_name:
                log.info("This model typically requires 'nitro_v4' parameter")
                log.info("Use Internals Manager to set modprobe parameter to 'nitro_v4'")
    except:
        pass
```

---

## 5. CPU Temperature Fallback Improvements

### Current Code Issue

The lm-sensors fallback regex may not match all sensor outputs.

### Location

File: `DivAcerManagerMax/Dashboard.axaml.cs`
Method: `GetCpuTemperature()` (around line 758)

### Suggested Improvement

```csharp
// Fallback to lm-sensors if available
var output = RunCommand("sensors", "");
if (!string.IsNullOrEmpty(output))
{
    // Try multiple regex patterns for different sensor formats
    var patterns = new[]
    {
        @"Package id \d+:\s+\+?(\d+\.\d+)°C",  // Intel: Package id 0: +85.0°C
        @"Tctl:\s+\+?(\d+\.\d+)°C",            // AMD: Tctl: +85.0°C
        @"CPU Temperature:\s+\+?(\d+\.\d+)°C", // Generic
        @"Core 0:\s+\+?(\d+\.\d+)°C",          // Core temp
        @"(\d+\.\d+)°C\s+\(high"               // With high threshold
    };
    
    foreach (var pattern in patterns)
    {
        var match = Regex.Match(output, pattern);
        if (match.Success)
        {
            if (double.TryParse(match.Groups[1].Value, out var tempC))
            {
                Console.WriteLine($"CPU temperature from sensors: {tempC}°C");
                return Math.Round(tempC, 1);
            }
        }
    }
}
```

---

## Summary

These improvements would make DAMX more robust and work better out-of-the-box for various hardware configurations, especially:

1. **AMD CPU users** (k10temp sensor support)
2. **Nitro 5 series** (AN515-43, AN515-44, etc.)
3. **Users with kernel updates** (better error messages and auto-recovery)

All suggestions are backward compatible and don't break existing functionality.

