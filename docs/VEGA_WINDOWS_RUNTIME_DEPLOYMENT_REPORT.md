# VEGA ARIES — Windows Qt Runtime Deployment Diagnosis & Fix Report

**Repository**: `C:\dev\qgc\qgroundcontrol-vega` (branch `master`, uncommitted working tree)
**Reference Firmware (read-only)**: `C:\dev\vega-aries-firmware-nidar-2026` (untouched)
**Executable**: `C:\dev\qgc\qgroundcontrol-vega\build\Windows-debug\Debug\QGroundControl.exe` (`143,957,504` bytes, `CMAKE_BUILD_TYPE=Debug`)
**Qt Installation**: `C:\Qt\6.12.0\msvc2022_64` (`windeployqt.exe`)

---

## 1. Pre-Fix Diagnosis

Inspection of the failing `Windows-debug` build and host environment established the following facts before applying the fix:

1. **Executable and Build Configuration**: Only one `QGroundControl.exe` existed under `build\`: `C:\dev\qgc\qgroundcontrol-vega\build\Windows-debug\Debug\QGroundControl.exe`, built with CMake `Windows-debug` (`CMAKE_BUILD_TYPE=Debug`, Ninja `1.13.2`, MSVC `19.51.36248.0`, `Qt6_DIR=C:/Qt/6.12.0/msvc2022_64/lib/cmake/Qt6`, `WINDEPLOYQT_EXECUTABLE=C:/Qt/6.12.0/msvc2022_64/bin/windeployqt.exe`).
2. **Missing Platform Plugin Directory in Build Output**: Before the fix, `build\Windows-debug\Debug\` contained only `QGroundControl.exe`, `.ilk`, `.pdb`, and `qt.conf` (`MergeQtConf = true`, `QmlImports = C:/dev/qgc/qgroundcontrol-vega/build/Windows-debug/qml`), with no `platforms\` or `plugins\platforms\` directory and no Qt/GStreamer DLLs.
3. **Qt SDK Platform Plugin Verification**: `C:\Qt\6.12.0\msvc2022_64\plugins\platforms\` contained `qdirect2d.dll`, `qdirect2dd.dll`, `qminimal.dll`, `qminimald.dll`, `qoffscreen.dll`, `qoffscreend.dll`, `qwindows.dll`, and matching Debug `qwindowsd.dll` (`4,664,120` bytes, FileVersion `6.12.0.0`).
4. **`qwindowsd.dll` Dependencies (`dumpbin /dependents`)**: Direct imports are `Qt6Guid.dll`, `Qt6Cored.dll`, MSVC Debug CRT (`MSVCP140D.dll`, `VCRUNTIME140_1D.dll`, `VCRUNTIME140D.dll`, `ucrtbased.dll`), and Windows system DLLs/API sets (`ADVAPI32.dll`, `COMDLG32.dll`, `d3d9.dll`, `dwmapi.dll`, `GDI32.dll`, `IMM32.dll`, `KERNEL32.dll`, `mscms.dll`, `ole32.dll`, `OLEAUT32.dll`, `SETUPAPI.dll`, `SHELL32.dll`, `SHLWAPI.dll`, `UIAutomationCore.DLL`, `USER32.dll`, `WINMM.dll`, `WTSAPI32.dll`, `api-ms-win-*`).
5. **Qt Installation Alignment**: `QGroundControl.exe` dynamically links Qt6 Debug modules (`Qt6Cored.dll`, `Qt6Guid.dll`, `Qt6Qmld.dll`, `Qt6Quickd.dll`, `Qt6QuickControls2d.dll`, etc. — Qt Quick app, does not import `Qt6Widgetsd.dll`, though `Qt6Widgetsd.dll` `6.12.0.0` is present in `C:\Qt\6.12.0\msvc2022_64\bin\`). `C:\Qt\6.12.0\msvc2022_64\bin\Qt6Cored.dll` is the only Debug `Qt6Cored.dll` on `C:`.
6. **Environment Variables & `PATH` Contamination Check**: `QT_PLUGIN_PATH` and `QT_QPA_PLATFORM_PLUGIN_PATH` were unset across `Process`, `User`, and `Machine` scopes; neither `C:\Qt\6.12.0\msvc2022_64\bin` nor GStreamer nor other Qt installations (Oracle VirtualBox `Qt6*VBox.dll`, STM32CubeProgrammer Release `Qt6*.dll`) appeared on `User`/`Machine` `PATH`.
7. **Captured Startup Failures**:
   - Launching `build\Windows-debug\Debug\QGroundControl.exe` from a clean shell exited before `main()` with `0xC0000135` (`STATUS_DLL_NOT_FOUND`).
   - With Qt6 Debug `bin` on `PATH` and unresolved platform plugin (`QT_DEBUG_PLUGINS=1`), Qt scanned `C:/Qt/6.12.0/msvc2022_64/plugins/platforms` (skipping Release `*.dll` with `"Cannot mix debug and release libraries"`) and empty `build/Windows-debug/Debug/platforms`, failing with: `qt.qpa.plugin: Could not find the Qt platform plugin ... This application failed to start because no Qt platform plugin could be initialized.`
   - Secondary install-tree defect: `cmake --install` initially omitted `gstrtspserver-1.0-0.dll` and `gstcheck-1.0-0.dll` (`0xC0000135` on `staging\bin\QGroundControl.exe`) because `cmake_path(GET _item STEM _stem)` stripped `.0` from `*-1.0.lib`.

---

## 2. Root Causes & Repairs

### Root Causes

1. `cmake/platform/Windows.cmake` lacked a `POST_BUILD` runtime deployment step into `$<TARGET_FILE_DIR:QGroundControl>` (`build\Windows-debug\Debug\`), while `cmake/install/Install.cmake`'s `qt_generate_deploy_qml_app_script` only runs during `cmake --install`. Launching `build\Windows-debug\Debug\QGroundControl.exe` directly or debugging it therefore found no Qt DLLs, no `platforms\qwindowsd.dll`, no QML runtime plugins, and no GStreamer runtime DLLs/plugins.
2. `cmake/GStreamer/Install.cmake:141` used `cmake_path(GET _item STEM _stem)` instead of `STEM LAST_ONLY`, truncating stems such as `gstrtspserver-1.0` to `gstrtspserver-1` and missing `.lib -> *.dll` matches during `cmake --install`.

### Applied Fixes (No Application Functionality Modified)

| File | Change | Purpose |
| :--- | :--- | :--- |
| `cmake/platform/DeployWindowsRuntime.cmake` | New CMake script (`POST_BUILD` target) | Invokes `C:/Qt/6.12.0/msvc2022_64/bin/windeployqt.exe` with `--debug` (`Debug` config) or `--release` (non-`Debug` configs, configured via generator expression), `--qmldir`, `--include-plugins qoffscreen`, SQL plugin exclusions, and `windeployqt`'s `bin` dir prepended to `PATH`; stages non-GPL `QGC_DEPLOY_GST_PLUGINS` (plus `videotestsrc`/`mpegtsmux` when `BUILD_TESTING`), GIO modules, `libproxy`, `gst-plugin-scanner.exe`, and GPL-policy-checked GStreamer DLL closure |
| `cmake/platform/Windows.cmake` | Added `QGC_WINDOWS_DEPLOY_BUILD_DIR` option (`ON`) & deferred `_qgc_windows_configure_runtime_deployment()` | Runs `DeployWindowsRuntime.cmake` as `QGroundControl` `POST_BUILD` step on Windows builds (excluding cross-compiles) |
| `cmake/GStreamer/Install.cmake` | Line 141: `STEM` -> `STEM LAST_ONLY` | Fixes `.lib -> *.dll` stem matching for `*-1.0.lib` GStreamer libraries during `cmake --install` |

> **Note on Release builds**: `Windows.cmake` passes `$<IF:$<CONFIG:Debug>,--debug,--release>` to `DeployWindowsRuntime.cmake`, so Release builds are configured for `windeployqt --release` by inspection; only the existing `Windows-debug` (`Debug`) configuration was built and runtime-tested in this task.

---

## 3. Verified Runtime Dependencies (`build\Windows-debug\Debug\`)

- **Platform & Core Qt6 Debug DLLs** (all verified `FileVersion=6.12.0.0`, SHA-256 identical to `C:\Qt\6.12.0\msvc2022_64`):
  - `platforms\qwindowsd.dll` (`4,664,120` bytes, SHA-256 `595D94C685E3EC40652200DE54059235E7F7634E593B26491D98E078CB237C02`)
  - `platforms\qoffscreend.dll` (`345,912` bytes, SHA-256 `A57E063F26FEE16102833CAA1BD512BFF24932C98B47F4484E079251DC9D771D`)
  - `Qt6Cored.dll` (SHA-256 `DC3A8A73814C99AC4E29606792398636CDAC83748AE9636083C7B71F3ACFF6D3`), `Qt6Guid.dll` (SHA-256 `00D0AD46BD7E73CA2981531374EFB9F31F9C9A1DCDF6F257A748EF7624E86C15`), `Qt6Qmld.dll`, `Qt6Quickd.dll`, `Qt6QuickControls2d.dll`, `Qt6Networkd.dll`, `Qt6Bluetoothd.dll`, `Qt6Graphsd.dll`, `Qt6Locationd.dll`, `Qt6Multimediad.dll`, `Qt6MultimediaQuickd.dll`, `Qt6Positioningd.dll`, `Qt6PositioningQuickd.dll`, `Qt6Quick3Dd.dll`, `Qt6Sensorsd.dll`, `Qt6SerialPortd.dll`, `Qt6ShaderToolsd.dll`, `Qt6Sqld.dll`, `Qt6StateMachined.dll`, `Qt6Svgd.dll`, `Qt6Testd.dll`, `Qt6TextToSpeechd.dll`, `Qt6WebSocketsd.dll`, `Qt6Xmld.dll`, `Qt6HttpServerd.dll`, `Qt6Concurrentd.dll`, plus QML/Controls style/3D/Graphs/Dialogs/VectorImage supporting Qt6 DLLs.
- **Deployed Plugin Subdirectories**: `platforms` (2), `qml` (`1436` files), `qmltooling` (13), `imageformats` (9), `translations` (33), `generic` (1), `geoservices` (2), `iconengines` (1), `multimedia` (2), `networkinformation` (1), `position` (3), `sensors` (2), `sqldrivers` (1), `texttospeech` (3), `tls` (2), plus `opengl32sw.dll`, `d3dcompiler_47.dll`, `dxcompiler.dll`, `dxil.dll`.
- **MSVC Debug CRT (in executable dir, FileVersion `14.51.36247.0`)**: `concrt140d.dll`, `msvcp140_1d.dll`, `msvcp140_2d.dll`, `msvcp140d.dll`, `msvcp140d_atomic_wait.dll`, `msvcp140d_codecvt_ids.dll`, `vccorlib140d.dll`, `vcruntime140_1d.dll`, `vcruntime140_threadsd.dll`, `vcruntime140d.dll` (`ucrtbased.dll` resolves from Windows SDK / system runtime).
- **GStreamer / GLib / FFmpeg / TLS Runtime**: `gstreamer-1.0-0.dll`, `gst*-1.0-0.dll` (`gstapp`, `gstaudio`, `gstbase`, `gstcheck`, `gstcodecparsers`, `gstcodecs`, `gstcontroller`, `gstcuda`, `gstd3d11`, `gstd3d12`, `gstd3dshader`, `gstdxva`, `gstgl`, `gstmpegts`, `gstnet`, `gstpbutils`, `gstriff`, `gstrtp`, `gstrtsp`, `gstrtspserver`, `gstsdp`, `gsttag`, `gstvideo`), `gio-2.0-0.dll`, `glib-2.0-0.dll`, `gmodule-2.0-0.dll`, `gobject-2.0-0.dll`, `graphene-1.0-0.dll`, `avcodec-61.dll`, `avformat-61.dll`, `avfilter-10.dll`, `avutil-59.dll`, `swresample-5.dll`, `swscale-8.dll`, FFmpeg 9 LGPL DLLs (`avcodec-63.dll`, `avformat-63.dll`, `avutil-61.dll`, `swresample-7.dll`, `swscale-10.dll`), `libcrypto-3-x64.dll`, `libssl-3-x64.dll`, `dav1d.dll`, `openh264-7.dll`, `orc-0.4-0.dll`, `pcre2-8-0.dll`, `png16.dll`, `jpeg8.dll`, `bz2.dll`, `ffi-7.dll`, `intl-8.dll`, `proxy-1.dll`, `pxbackend-1.0.dll`, `z-1.dll`, `29` non-GPL GStreamer plugin DLLs in `build\Windows-debug\lib\gstreamer-1.0\`, and `build\Windows-debug\Debug\lib\` (`82` files including `gst-plugin-scanner.exe` and GIO modules).

---

## 4. Post-Fix Verification Results

All checks below ran after the final CMake edit in a clean stock environment (`QT_PLUGIN_PATH`, `QT_QPA_PLATFORM_PLUGIN_PATH`, `QML_IMPORT_PATH`, `GST_PLUGIN_SYSTEM_PATH` unset, no Qt/GStreamer added to `PATH`):

1. **Standalone Boot Test (`QGroundControl.exe --simple-boot-test --allow-multiple`, `QT_DEBUG_PLUGINS=1`)**:
   - Exited `0`.
   - Logged loading `C:/dev/qgc/qgroundcontrol-vega/build/Windows-debug/Debug/platforms/qwindowsd.dll`.
2. **Live GUI Window Launch (`QGroundControl.exe --allow-multiple`)**:
   - Opened visible titled window `['QGroundControl Daily']` (`Responding=True`).
   - Verified loaded process modules resolved directly from `C:\dev\qgc\qgroundcontrol-vega\build\Windows-debug\Debug\`: `qwindowsd.dll`, `Qt6Cored.dll`, `Qt6Guid.dll`; exited cleanly on close.
3. **Install-Tree Verification (`cmake --install build\Windows-debug --config Debug --prefix build\Windows-debug\staging`)**:
   - `cmake --install` exited `0` and included `gstrtspserver-1.0-0.dll` and `gstcheck-1.0-0.dll`.
   - `build\Windows-debug\staging\bin\QGroundControl.exe --simple-boot-test --allow-multiple` with `QT_DEBUG_PLUGINS=1` exited `0` and loaded `staging/plugins/platforms/qwindowsd.dll`.
4. **QML Rendering & VEGA Configuration UI (`VEGAVehicleConfigUITest`, clean stock `PATH`, `QT_QPA_PLATFORM=windows`, `QSG_RHI_BACKEND=d3d11`)**:
   - `Totals: 9 passed, 0 failed, 0 skipped, 0 blacklisted, 89455ms`.
   - Verified QML UI rendering and VEGA Vehicle Setup navigation across all 11 sections (`summary`, `frame`, `radio`, `flightModes`, `sensors`, `power`, `motors`, `safety`, `tuning`, `parameters`, `firmware`), parameter browser/filtering, frame config UI, Phase 3 pages, Phase 4 Flight Ops & Plan View, and Phase 5 Flight Intelligence UI.
5. **CTest Regression Slice (`-R "^(CMake\.AutogenGraph|VEGAPluginTest|GStreamerEnvironmentTest|GStreamerInitTest|GStreamerTest)$"`)**:
   - Passed (`4/5`): `CMake.AutogenGraph`, `GStreamerEnvironmentTest`, `GStreamerInitTest`, `GStreamerTest`.
   - Failed (`1/5`): `VEGAPluginTest` (`17 passed, 1 failed`, reproduced identically on standalone re-run) at pre-existing assertion `test/AutoPilotPlugins/VEGA/VEGAPluginTest.cc:1284` (`_testVegaDiagnosticsAndEventTimeline`, `diagnostics->eventCount()` `12` vs `10`), unrelated to Qt runtime deployment.
