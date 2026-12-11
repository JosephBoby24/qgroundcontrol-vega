# QGroundControl (VEGA ARIES) — Windows x64 Release

This document describes the standalone Windows x64 Release build and NSIS installer for the custom VEGA ARIES integration in QGroundControl.

## Download

- **GitHub Release**: <https://github.com/dennis-sabu/qgroundcontrol-vega/releases/tag/v5.2.0-vega.1>
- **Installer (`x64`)**: `VEGA-QGroundControl-Setup-x64.exe` (`108,619,016` bytes)
- **Checksum file**: `VEGA-QGroundControl-Setup-x64.exe.sha256`
- **SHA-256**: `e22188600d40e751e6f153b0f223b97ead00df6c4b9927a9febee246989a3959`

Verify the download in PowerShell before installing:

```powershell
Get-FileHash .\VEGA-QGroundControl-Setup-x64.exe -Algorithm SHA256
```

## Build & Toolchain Metadata

| Item | Value |
| --- | --- |
| Release tag | `v5.2.0-vega.1` (`f5fab30f3a0adf155b208587530d2c9f8639f9f7`) |
| Embedded QGC version | `5.2.0` (`5.2.0.0`, `QGC_STABLE_BUILD=ON`) |
| CMake preset | `Windows` (`Release`, `QGC_ENABLE_WERROR=ON`, IPO/LTO enabled, `QGC_BUILD_TESTING=OFF`) |
| Qt version | `Qt 6.12.0` (`msvc2022_64`) |
| Compiler / IDE | `MSVC 19.51.36248.0` (Visual Studio 2026 v18.0) |
| Build tools | `CMake 4.4.2`, `Ninja 1.13.2`, `NSIS 3.13` |
| Bundled GStreamer | `1.28.9` (`win-x86_64`, 27 LGPL plugins verified) |
| Executable metadata | `QGroundControl.exe` (`ProductName` / `FileDescription`: `QGroundControl (VEGA ARIES)`) |
| Installer package type | Solid LZMA NSIS x64 setup (`RequestExecutionLevel admin`) |

## Supported Environment

- **Operating System**: Windows 10 (64-bit) or Windows 11 (64-bit)
- **Privileges**: Administrator approval (UAC) during installation and uninstallation (installs under `Program Files` and registers system-wide shortcuts and Uninstall entry)
- **Prerequisites for End Users**: None. Qt6 runtime DLLs/plugins/QML modules, MSVC C++ runtime DLLs, and GStreamer runtime libraries/plugins are bundled inside the installer.

## Installation Steps

1. Download `VEGA-QGroundControl-Setup-x64.exe` from the `v5.2.0-vega.1` GitHub Release.
2. Verify the SHA-256 checksum matches `e22188600d40e751e6f153b0f223b97ead00df6c4b9927a9febee246989a3959`.
3. Double-click `VEGA-QGroundControl-Setup-x64.exe`. If Windows SmartScreen warns about an unrecognized publisher (the installer is unsigned), choose **More info** -> **Run anyway**.
4. Approve the Windows UAC prompt.
5. On **Install Options**, choose whether to check **Create QGroundControl Desktop Icon** (optional; system `PATH` remains unmodified by default).
6. Accept or customize the destination directory and Start Menu folder, then complete installation.
7. Launch **QGroundControl** from the Start Menu (`QGroundControl` or `QGroundControl (GPU Safe Mode)` if using software rendering on older GPUs), the optional Desktop shortcut, or the finish-page **Run** checkbox.

## Uninstallation Steps

1. Open Windows **Settings -> Apps -> Installed apps** (or **Control Panel -> Programs and Features**), locate **QGroundControl (VEGA ARIES)**, and choose **Uninstall** (or run `QGroundControl-Uninstall.exe` inside the installation directory).
2. Silent automated uninstall command (preserving user settings with `-LEAVE_DATA=1`):

   ```powershell
   & "C:\Program Files\QGroundControl\QGroundControl-Uninstall.exe" /S -LEAVE_DATA=1
   ```

3. Without `-LEAVE_DATA=1`, the uninstaller also removes stored application settings/logs along with `bin\QGroundControl.exe`, shortcuts, crash-dump registry keys, and the HKLM Uninstall registration.

## Known Limitations

- **RAM-Only VEGA Parameters**: All 105 VEGA ARIES parameters currently live in volatile firmware RAM and reset to firmware defaults on reboot or power cycle. PID and mixer parameters are visible but read-only because this firmware build has no active flight-control or motor-output path.
- **Firmware Capability Boundaries**: Arming, flight mode switching, motor/ESC test outputs, non-volatile flash parameter storage, runtime MAVLink sensor/radio calibration, geofence, RTL, and onboard mission execution are not implemented in the current `ARIES020` firmware and remain intentionally disabled in the UI.
- **Unsigned Installer**: No Authenticode code-signing certificate is applied in this release.
- **Hardware & Elevated UAC Scope**:
  - Clean-environment Release execution (all 243 PE binaries audited with `pe_dependency_audit.py`, `verify_executable.py` boot check + GStreamer self-test, and scrubbed-`PATH` standalone launch showing window title `QGroundControl (VEGA ARIES)`) was verified on Windows 11.
  - Interactive elevated UAC execution of `VEGA-QGroundControl-Setup-x64.exe` could not run unattended in the non-elevated automation shell (`RequestExecutionLevel admin`).
  - Physical VEGA ARIES hardware board connection over USB/UART has not yet been tested against this installer build (software verification used VEGA MockLink).
