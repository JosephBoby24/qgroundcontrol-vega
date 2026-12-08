# VEGA ARIES — Phase 5 Verification & Test Report

**Repository**: `C:\dev\qgc\qgroundcontrol-vega` (branch `master`)
**Build configuration**: `Windows-debug` preset, Qt `6.12.0` MSVC 2022 x64, MSVC `14.51` (VS 18), Ninja, `QGC_ENABLE_WERROR=ON`
**Verification date**: 2026-12-08/09, after the last C++/QML edit and after `clang-format --fix`.

---

## 1. Build

Build shell initialized with
`"C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"`.

```bat
cmake --build --preset Windows-debug --parallel 8
```

| Check | Result |
| :--- | :--- |
| Incremental Debug build (new sources, plugin wiring, tests) | **PASS** — exit `0` |
| `ninja` completion | `ninja: no work to do` on the confirmation run |
| Warnings-as-errors | No `C4xxx`/`C2xxx` warnings; `QGC_ENABLE_WERROR=ON` in force |

Two compile defects were found and fixed during this build loop (see §5).

---

## 2. Automated tests

All test binaries live in `build\Windows-debug\Debug\QGroundControl.exe` and were launched with the Qt
`bin`, GStreamer `install\bin`, and build `Debug` directories on `PATH`, with
`QT_QPA_PLATFORM=windows`, `QSG_RHI_BACKEND=d3d11`, `QT_LOGGING_RULES=*.debug=false`.

### A. VEGA unit and integration suite

```powershell
QGroundControl.exe --unittest:VEGAPluginTest --allow-multiple
```

**Result: PASS — exit `0`, `Totals: 18 passed, 0 failed, 0 skipped, 0 blacklisted, 28945ms`.**

New Phase 5 cases:

| Case | Coverage | Result |
| :--- | :--- | :--- |
| `_testVegaSessionAnalytics` | Session start/reset, fresh sampling, measured GNSS speed feeding calculated max/average, GNSS MSL altitude source, source switch to barometric AGL restarting the range, stale period counted without contributing samples, availability dropping below 100 %, summary text marked "calculated" and stating airspeed is unavailable | PASS |
| `_testVegaDiagnosticsAndEventTimeline` | 9 diagnostics each carrying id/category/severity/description/timestamp/status/evidence class, severity labels, GNSS fix acquired event, fix loss → `WARNING` with `Inspection required` evidence, critical battery → `ERROR`, `STATUSTEXT` → firmware-reported `WARNING`, no duplicate events on repeated identical bursts, chronological ordering, bounded timeline, `clearEvents()` | PASS |
| `_testVegaTelemetryLogAnalysis` | Synthetic QGC `.tlog` (7 records incl. 5 s hole): message/heartbeat/sys_status/gnss/statustext counts, duration, monotonic timestamps, one 5 s gap, battery 11.85 V, ground speed 5.0 m/s, AGL 3.5 m, VEGA identity from `AUTOPILOT_VERSION`, `STATUSTEXT` text; truncated trailing record reported as a limitation; 64-byte garbage file rejected with an error; missing file reports "Unable to open"; `clear()` resets | PASS |

Pre-existing Phase 1–4 cases in the same suite all still pass (15 of the 18 entries).

### B. VEGA Vehicle Setup Qt Quick UI suite

```powershell
QGroundControl.exe --unittest:VEGAVehicleConfigUITest --allow-multiple
```

**Result: PASS — exit `0`, `Totals: 9 passed, 0 failed, 0 skipped, 0 blacklisted, 119064ms`.**

New Phase 5 case `_testVegaPhase5FlightIntelligenceUI`: opens the new **Flight Intelligence** section,
verifies the page renders, the session analytics card shows the calculated GNSS ground-speed summary,
the diagnostics card lists all 9 diagnostics with child rows, the explicitly-unavailable measurements
row exists, the event timeline renders and clears to zero events, and an unreadable log path surfaces
`Unable to open` in the log card.

Phase 4 `_testVegaPhase4FlightOpsAndPlanViewUI` still passes with the new "Telemetry Integrity &
Availability" card on the Flight Ops page.

### C. QGC regression suites run in this session

| Suite | Command | Result |
| :--- | :--- | :--- |
| `FirmwarePluginTest` | `--unittest:FirmwarePluginTest` | **PASS** — exit `0`, `15 passed` |
| `VehicleReadinessTest` | `--unittest:VehicleReadinessTest` | **PASS** — exit `0`, `31 passed` |
| `GenericFirmwareCommandFallbackTest` | `--unittest:GenericFirmwareCommandFallbackTest` | **PASS** — exit `0`, `3 passed` |

Not re-run in this session (unchanged by Phase 5): `ParameterManagerTest`, `VehicleLinkManagerTest`,
and the non-VEGA UI suites. They were run to completion in the Phase 4 verification and no Phase 1–4
parameter, link, or readiness source was modified by Phase 5.

### D. Application startup

```powershell
QGroundControl.exe --simple-boot-test --allow-multiple
```

**Result: PASS — exit `0`.**

A full interactive GUI smoke run (visible main window, manual click-through) was **not** performed in
this session; only the boot test and the Qt Quick UI suites above.

---

## 3. Static analysis and formatting

Tooling run through `tools/analyze.py` with `tools/.venv/Scripts` and the Qt `bin` on `PATH`.

| Check | Command | Scope | Result |
| :--- | :--- | :--- | :--- |
| `clang-format` | `python tools/analyze.py --tool clang-format` | 28 changed/created C++ files | **PASS** — `All files properly formatted` (exit `0`) after one `--fix` pass |
| `qmllint` | `python tools/analyze.py --tool qmllint` | 15 changed/created QML files | **PASS** — `qmllint: passed (15 files)`; only pre-existing unqualified-access warnings in `src/Toolbar/MainStatusIndicator.qml` |
| `vehicle-null-check` | `python tools/analyze.py --tool vehicle-null-check` | 28 files | **PASS** |
| `git diff --check` | `git diff --check` | whole working tree | **PASS** — exit `0` (CRLF notices only) |

`qt-translate-noop-check`, `just lint` (full pre-commit set) and `just test` (whole CTest run) were not
executed; the checks above are the ones that cover the touched C++/QML files.

---

## 4. What was actually exercised vs not

Exercised: Debug build, VEGA unit/integration suite, VEGA Qt Quick UI suite, three generic regression
suites, boot test, formatter/linter/null-check.

Not exercised: hardware-in-the-loop with a physical VEGA ARIES controller or real uBlox receiver,
Release build, Windows installer, clean-machine installation, manual GUI smoke, full `ctest` label runs,
sanitizer presets, and log analysis of a real recorded flight log (only synthetic `.tlog` data).

---

## 5. Defects found and repaired during verification

| Symptom | Root cause | Repair |
| :--- | :--- | :--- |
| `C2338: Pointer Meta Types must either point to fully-defined types` in `moc_VEGAAutoPilotPlugin.cpp` (and cascading `C2737` for the three new models) | New pointer `Q_PROPERTY`s in `VEGAAutoPilotPlugin` referenced forward-declared types | Added `Q_MOC_INCLUDE` for the three new headers |
| `C4834: discarding return value of [[nodiscard]]` (treated as error) | A stray `diagnostics->events();` call in the test loop | Removed the call |
| `C4309: truncation of constant value` | `int8_t battery_remaining = 255` in synthetic `SYS_STATUS` | Set the firmware's actual sentinel `-1` |
| Analytics availability assertion failed | Availability is 100 % until stale time actually accrues after the first stale sample | Test now polls while sampling until availability drops below 100 % |
| Exact analytics sample counts failed intermittently | The 1 Hz sample timer can add samples between manual samples | Assertions relaxed to lower bounds where the timer may interleave; value assertions kept |
| `ReferenceError: tr is not defined` in `VEGAFlightOpsPage.qml` | QML does not provide `tr()` | Changed to `qsTr()` |
| `TypeError: Cannot assign to read-only property "telemetry"` | New page declared `readonly property var telemetry` while the setup view binds `telemetry` on load | Made `telemetry` a writable property the setup view binds |
| `failed to load: ":/qmlimages/VibrationPageIcon.png"` in strict-log UI tests | Icon alias for that resource has no `.png` extension | Switched the section icon to the registered `/qmlimages/OnboardLogIcon.svg` |

No test was removed, skipped, or weakened in its value assertions to obtain a passing run.

---

## 6. Hardware validation status

Not performed. No physical VEGA ARIES v3.0 controller or external uBlox GNSS receiver was attached.
Required bench work: live analytics sampling, GNSS fix acquisition/loss transitions, battery threshold
diagnostics, `STATUSTEXT` capture, deliberate link interruption (stale → recovery), and analysis of a
`.tlog` recorded from a real session. The firmware repository was inspected read-only and not modified.
