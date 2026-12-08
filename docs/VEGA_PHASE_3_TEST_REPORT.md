# VEGA ARIES — Phase 3 Verification & Test Report

**Repository**: `C:\dev\qgc\qgroundcontrol-vega` (`master`, base commit `85339d38128a75d7e45f2564a2220048132a4650` + Phase 1–3 working tree)
**Build Configuration**: `Windows-debug` (Qt `6.12.0` MSVC 2022 x64, VS 2026 / MSVC `14.51`, CMake `4.4.2`, Ninja, `QGC_ENABLE_WERROR=ON`)
**Verification Date**: Final verification run executed after the last C++/QML edit.

---

## 1. Final Build & Runtime Smoke Verification

| Check | Command / Mode | Result | Notes |
| :--- | :--- | :--- | :--- |
| Incremental Debug Build | `cmake --build --preset Windows-debug --parallel 8` | **PASS** (exit `0`) | Zero compiler errors, zero `/WX` warnings |
| Application Boot Test | `QGroundControl.exe --simple-boot-test --allow-multiple` (`windows`/`d3d11`) | **PASS** (exit `0`) | Clean startup and exit |
| Live GUI Launch Smoke | `QGroundControl.exe --allow-multiple` | **PASS** (`alive=True`, `responding=True`) | Main window initialized and responded within 4 s, closed cleanly |
| Read-Only Firmware Repo Check | `git -C C:\dev\vega-aries-firmware-nidar-2026 rev-parse HEAD` & `status --short` | **PASS** (`afaae987287a86a3068e990573388fc1c58900c7`) | Pre-existing workspace state untouched |

---

## 2. Automated Test Suites

### A. VEGA Integration & Unit Tests (`VEGAPluginTest`)
Executed via CTest (`ctest --test-dir build\Windows-debug -R "^VEGAPluginTest$" --output-on-failure -V`):
- **Result**: **PASS** — `Totals: 12 passed, 0 failed, 0 skipped, 0 blacklisted, 20141ms` (CTest `21.21 sec`).
- **Cases Verified**:
  1. `initTestCase`
  2. `_testCustomVersionDetection`
  3. `_testGenericAutopilotNotHijacked`
  4. `_testVegaAriesIdentificationAndCapabilities`
  5. `_testParameterMetadataAndMockLinkConsistency`
  6. `_testWireEncodingAndDecoding`
  7. `_testParameterReadLifecycleAndFaults`
  8. `_testParameterWriteValidationRejectionTimeoutAndReboot`
  9. `_testVegaTelemetryAndBatteryFromSysStatus` (`SYS_STATUS` battery voltage vs `UINT16_MAX`, `PWR_RIP`, `HIGHRES_IMU`/`SCALED_IMU`, `ATTITUDE`, `GPS_RAW_INT`, `SERVO_OUTPUT_RAW` zeros, `SYS_HLTH`/`CPU_PCT`/`LOOP_HZ`, `STATUSTEXT` log clear, disconnect cleanup)
  10. `_testVegaSensorParamsValidationAndRejection` (RAM bias/baro edits, cross-field `BARO_MIN_PA >= BARO_MAX_PA` rejection, out-of-range `IMU_WARMUP` rejection, read-only enforcement, reboot reset)
  11. `_testVegaUnsupportedCommandsAndFaultStates` (null `Vehicle*` model guards, `COMPONENT_ARM_DISARM -> DENIED`, `PREFLIGHT_CALIBRATION`/`DO_MOTOR_TEST`/`DO_SET_MODE -> UNSUPPORTED`, IMU/Baro/GNSS/Power/`SYS_HLTH` fault transitions)
  12. `cleanupTestCase`

### B. VEGA Vehicle Setup UI Tests (`VEGAVehicleConfigUITest`)
Executed directly with D3D11/Windows Qt Quick backend (`QT_QPA_PLATFORM=windows`, `QSG_RHI_BACKEND=d3d11`, `QGroundControl.exe --unittest:VEGAVehicleConfigUITest --allow-multiple`):
> [!NOTE]
> CTest's `DartConfiguration.tcl` forces `QT_QPA_PLATFORM=offscreen` + `QT_QUICK_BACKEND=software`, which triggers an upstream Qt Quick 3D `View3D` assertion in `qquick3dviewport.cpp` (`NoSanitizer` UI tests). Running the UI test binary under native `windows` + `d3d11` exercises the full rendered QML scene.
- **Result**: **PASS** — `Totals: 7 passed, 0 failed, 0 skipped, 0 blacklisted, 66665ms` (exit `0`).
- **Cases Verified**:
  1. `initTestCase`
  2. `_testVegaConfigAllElevenSections`
  3. `_testGenericVehicleUsesStockConfigView`
  4. `_testVegaParameterBrowserAndFiltering`
  5. `_testVegaFrameConfigurationUI` (confirmed `Quad (1)` badge, `SERVO_OUTPUT_RAW` readout, disabled motor test & flash save buttons, `FRAME_TYPE` Plus/X draft/apply/reboot flow)
  6. `_testVegaPhase3PagesAndControls` (Summary live telemetry, Sensors disabled calibration + live telemetry + `VEGAParamRowEditor` `GYRO_BIAS_X_MDPS` RAM edit, Power `11.85 V` + `85.0 mV` ripple + `Unsupported` current/SoC badges, Radio `0` channels + `Unavailable` RSSI + disabled cal button, Safety `sys_health` metrics + `STATUSTEXT` log clear + disabled arming button)
  7. `cleanupTestCase`

### C. Core QGC Regression Suites (`ctest`)
Executed via `ctest --test-dir build\Windows-debug`:

| Suite | Result | Counts |
| :--- | :--- | :--- |
| `ParameterManagerTest.1` | **PASS** (`16.62 sec`) | `20 passed, 0 failed, 0 skipped, 0 blacklisted` |
| `ParameterManagerTest.2` | **PASS** (`21.52 sec`) | `13 passed, 0 failed, 0 skipped, 0 blacklisted` |
| `ParameterManagerTest.3` | **PASS** (`16.22 sec`) | `13 passed, 0 failed, 0 skipped, 0 blacklisted` |
| `FirmwarePluginTest` | **PASS** (`0.63 sec`) | `15 passed, 0 failed, 0 skipped, 0 blacklisted` |
| `GenericFirmwareCommandFallbackTest` | **PASS** (`1.06 sec`) | `3 passed, 0 failed, 0 skipped, 0 blacklisted` |
| `VehicleLinkManagerTest` | **PASS** (`17.93 sec`) | `8 passed, 0 failed, 0 skipped, 0 blacklisted` |
| `VehicleReadinessTest` | **PASS** (`0.63 sec`) | `31 passed, 0 failed, 0 skipped, 0 blacklisted` |

All **8/8** selected CTest suites (`100%`) passed.

---

## 3. Static Analysis & Style Checks

| Tool / Check | Scope | Result |
| :--- | :--- | :--- |
| `tools/analyzers/clang_format.py` | All 12 modified/created VEGA, `MockLink`, and test C++ files | **PASS** (exit `0`) |
| `clang-format --lines 133:141 --dry-run --Werror` | Changed lines in `src/Vehicle/StandardModes.cc` | **PASS** (exit `0`) |
| `tools/analyzers/vehicle_null_check.py` | All 13 modified/created C++ files | **PASS** (exit `0`) |
| `tools/analyzers/qt_translate_noop_check.py` | All 13 modified/created C++ files | **PASS** (exit `0`) |
| `qmllint.exe` | All 7 Phase 3 new/rewritten VEGA QML files | **PASS** (exit `0`, zero warnings/errors) |
| `git diff --check` | Full working tree | **PASS** (exit `0`) |

---

## 4. Known Scope Boundaries / Hardware Testing Status

- All Phase 3 telemetry, command rejection (`DENIED`/`UNSUPPORTED`), fault injection, and UI flows were verified against VEGA ARIES firmware source ground truth and `MockLink::startVegaAriesMockLink()`.
- No physical VEGA ARIES v3.0 hardware controller was attached to this workstation during Phase 3 software verification; hardware-in-the-loop bench testing over UART0/USB remains recommended prior to field flight.
