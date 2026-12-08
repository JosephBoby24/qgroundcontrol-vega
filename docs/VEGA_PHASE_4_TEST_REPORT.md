# VEGA ARIES — Phase 4 Verification & Test Report

**Repository**: `C:\dev\qgc\qgroundcontrol-vega` (branch `master`, base commit `85339d38128a75d7e45f2564a2220048132a4650` + Phase 1–4 working tree)
**Build Configuration**: `Windows-debug` (Qt `6.12.0` MSVC 2022 x64, VS 2026 / MSVC `14.51`, CMake `4.4.2`, Ninja, `QGC_ENABLE_WERROR=ON`)
**Verification Date**: 2026-12-08, after the last C++/QML/static-analysis edit.

---

## 1. Build & Runtime Smoke Verification

All commands were run from the repository root. The build shell was initialized with
`call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"`; test
processes used the runtime prefixes below.

```powershell
$env:PATH = 'C:\Qt\6.12.0\msvc2022_64\bin;<repo>\.cache\CPM\gstreamer-win-x86_64-1.28.9\install\bin;<repo>\build\Windows-debug\Debug;' + $env:PATH
$env:QT_ASSUME_STDERR_HAS_CONSOLE='1'; $env:QT_FORCE_STDERR_LOGGING='1'
$env:QT_QPA_PLATFORM='windows'; $env:QSG_RHI_BACKEND='d3d11'; $env:QT_LOGGING_RULES='*.debug=false'
```

| Check | Command | Result | Notes |
| :--- | :--- | :--- | :--- |
| Incremental Debug Build | `cmake --build --preset Windows-debug --parallel 8` | **PASS** (exit `0`) | `ninja: no work to do.` — the executable already contains the final link of all verified sources |
| Application Boot Test | `QGroundControl.exe --simple-boot-test --allow-multiple` | **PASS** (exit `0`, `17.1 s`) | Clean startup and exit |
| Live GUI Launch Smoke | `QGroundControl.exe --allow-multiple` | **PASS** | After 10 s: `alive=True`, `responding=True`, visible top-level window title `QGroundControl Daily`; terminated after observation |
| Firmware Repository Check (read-only) | `git -C C:\dev\vega-aries-firmware-nidar-2026 rev-parse HEAD` / `status --short` | **PASS** | HEAD `afaae987287a86a3068e990573388fc1c58900c7`; 10 pre-existing working-tree entries, unmodified by this verification |

> [!NOTE]
> `QGroundControl.exe` is a GUI-subsystem binary. Tests were launched with
> `Start-Process -Wait -PassThru -RedirectStandardOutput/-RedirectStandardError` and judged by
> `ExitCode` plus the QtTest `Totals:` line, not by an interactive console.

---

## 2. Automated Test Suites

All test binaries are part of `build\Windows-debug\Debug\QGroundControl.exe` and were invoked with
`--unittest:<Suite> --allow-multiple`.

### A. VEGA Integration & Unit Tests (`VEGAPluginTest`)

```powershell
QGroundControl.exe --unittest:VEGAPluginTest --allow-multiple
```

- **Result**: **PASS** — exit `0`, `Totals: 15 passed, 0 failed, 0 skipped, 0 blacklisted, 26714ms`.
- **Cases**:
  1. `initTestCase`
  2. `_testCustomVersionDetection`
  3. `_testGenericAutopilotNotHijacked`
  4. `_testVegaAriesIdentificationAndCapabilities`
  5. `_testParameterMetadataAndMockLinkConsistency`
  6. `_testWireEncodingAndDecoding`
  7. `_testParameterReadLifecycleAndFaults`
  8. `_testParameterWriteValidationRejectionTimeoutAndReboot`
  9. `_testVegaTelemetryAndBatteryFromSysStatus`
  10. `_testVegaSensorParamsValidationAndRejection`
  11. `_testVegaUnsupportedCommandsAndFaultStates`
  12. `_testVegaFlightModesReadinessAndCapabilities` — empty flight-mode list, `PreFlight`/`Armed` labels, `setFlightMode` refused, `supportsArming`/`supportsSetHome`/`supportsMissionUpload` false, readiness `canArm`/`canTakeoff`/`canStartMission` false, `airspeedValid` false.
  13. `_testVegaDashboardTelemetryStalenessAndGnss` — 3D fix/satellites/MSL altitude/ground speed/baro AGL validity, timeout-driven staleness while link stays active, immediate clearing on fresh packets.
  14. `_testVegaReliabilityAndMissionProtocol` — accepted/denied/unsupported command history, dropped-ACK retry recovery, full timeout recorded, duplicate ACK tolerated, empty mission download and interrupted-download recovery, upload refused without starting a transfer, clean teardown on disconnect.
  15. `cleanupTestCase`

### B. VEGA Vehicle Setup UI Tests (`VEGAVehicleConfigUITest`)

```powershell
QGroundControl.exe --unittest:VEGAVehicleConfigUITest --allow-multiple
```

- **Result**: **PASS** — exit `0`, `Totals: 8 passed, 0 failed, 0 skipped, 0 blacklisted, 112230ms`.
- **Cases**:
  1. `initTestCase`
  2. `_testVegaConfigAllElevenSections`
  3. `_testGenericVehicleUsesStockConfigView`
  4. `_testVegaParameterBrowserAndFiltering`
  5. `_testVegaFrameConfigurationUI`
  6. `_testVegaPhase3PagesAndControls`
  7. `_testVegaPhase4FlightOpsAndPlanViewUI` — opens the Flight Ops section, verifies the dashboard renders and Arm/Takeoff/RTL are disabled, runs a version query and mission download, clears command history, checks the Flight Modes page read-only button, and verifies the Plan View Upload button is disabled with the unsupported hint.
  8. `cleanupTestCase`

Isolated Phase 4 UI case:

```powershell
QGroundControl.exe --unittest:VEGAVehicleConfigUITest --unittest-shard:6/6 --allow-multiple
```

- **Result**: **PASS** — exit `0`, `Totals: 3 passed, 0 failed, 0 skipped, 0 blacklisted, 21096ms`
  (`initTestCase`, `_testVegaPhase4FlightOpsAndPlanViewUI`, `cleanupTestCase`).

> [!NOTE]
> CTest's generated `DartConfiguration.tcl` forces `QT_QPA_PLATFORM=offscreen` +
> `QT_QUICK_BACKEND=software` for UI tests, which triggers an upstream Qt Quick 3D
> `View3D` assertion in `qquick3dviewport.cpp`. The UI suites were therefore run directly with the
> native `windows` + `d3d11` backend, as in Phase 3. The benign Qt warning
> `QQuickPinchArea ... overrides a member of the base object` does not fail the run.

### C. Core QGC Regression Suites

| Suite | Command | Result | Counts |
| :--- | :--- | :--- | :--- |
| `FirmwarePluginTest` | `QGroundControl.exe --unittest:FirmwarePluginTest --allow-multiple` | **PASS** (exit `0`, `1 s`) | `15 passed, 0 failed, 0 skipped, 0 blacklisted, 59ms` |
| `ParameterManagerTest` | `QGroundControl.exe --unittest:ParameterManagerTest --allow-multiple` | **PASS** (exit `0`, `62.7 s`) | `42 passed, 0 failed, 0 skipped, 0 blacklisted, 61102ms` |
| `VehicleLinkManagerTest` | `QGroundControl.exe --unittest:VehicleLinkManagerTest --allow-multiple` | **PASS** (exit `0`, `20.2 s`) | `8 passed, 0 failed, 0 skipped, 0 blacklisted, 18750ms` |
| `VehicleReadinessTest` | `QGroundControl.exe --unittest:VehicleReadinessTest --allow-multiple` | **PASS** (exit `0`, `1 s`) | `31 passed, 0 failed, 0 skipped, 0 blacklisted, 91ms` |
| `GenericFirmwareCommandFallbackTest` | `QGroundControl.exe --unittest:GenericFirmwareCommandFallbackTest --allow-multiple` | **PASS** (exit `0`, `2 s`) | `3 passed, 0 failed, 0 skipped, 0 blacklisted, 606ms` |

**All 7 requested suites passed: 122 test functions total (including `init`/`cleanup`), 0 failures, 0 skips.** No tests were removed or skipped to obtain a passing build.

---

## 3. Static Analysis & Style Checks

| Tool / Check | Command | Scope | Result |
| :--- | :--- | :--- | :--- |
| `clang-format` | `tools\.venv\Scripts\python.exe tools\analyze.py --tool clang-format` (with `.venv\Scripts` on `PATH`) | 22 changed/created C++ files | **PASS** — exit `0`, `All files properly formatted` |
| `vehicle-null-check` | `tools\.venv\Scripts\python.exe tools\analyze.py --tool vehicle-null-check` | 22 changed/created C++ files | **PASS** — exit `0` |
| `qt-translate-noop-check` | `tools\.venv\Scripts\python.exe tools\analyze.py --tool qt-translate-noop-check` | 22 changed/created C++ files | **PASS** — exit `0` |
| `qmllint` | `tools\.venv\Scripts\python.exe tools\analyze.py --tool qmllint` (Qt `bin` on `PATH`) | 14 changed/created QML files | **PASS** — exit `0`, `qmllint: passed (14 files)`; pre-existing unqualified-access warnings only |
| `git diff --check` | `git diff --check` | Full working tree | **PASS** — exit `0`; CRLF conversion warnings only, no whitespace errors |

---

## 4. Failure Diagnosis During Verification

| Symptom | Diagnosis | Resolution |
| :--- | :--- | :--- |
| `cl.exe` fatal `C1083: Cannot open include file: 'chrono'` | Build shell had no MSVC environment (`INCLUDE` empty). Environment issue, not a source defect. | Build under `vcvars64.bat`. |
| Process start failed with `0xc0000135` | Runtime DLL search path incomplete. Environment issue. | Launch with Qt `bin`, GStreamer `install\bin`, and build `Debug` on `PATH`. |
| Flight Ops UI object `vegaFlightOps_root` missing | QML referenced non-existent `badgeLabelOverride`; page failed to instantiate. | Renamed to `badgeLabel`; UI suite now passes. |
| Plan View hint did not mention unsupported upload | Generic `PlanView.statusHint` masked the VEGA-specific message. | Gave the unsupported-upload hint precedence with warning color; UI suite now passes. |
| Two strict-log unit failures | Expected framework warnings were unhandled. | Added targeted `ignoreLogMessage` entries; assertions unchanged. |

---

## 5. Known Scope Boundaries / Hardware Status

- All Phase 4 behavior was verified against VEGA ARIES firmware source ground truth and `MockLink` deterministic simulation (GNSS, staleness, ACK drop/duplicate, mission-drop recovery).
- No physical VEGA ARIES v3.0 controller was attached during this verification. Hardware-in-the-loop bench testing over UART0/USB — including a real external uBlox GNSS receiver and `.tlog` capture on link loss — remains recommended before field use.
- The firmware repository was inspected read-only; its pre-existing dirty working tree was not changed.
- Phase 5 was not started.
