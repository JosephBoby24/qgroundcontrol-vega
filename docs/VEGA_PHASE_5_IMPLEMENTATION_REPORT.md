# VEGA ARIES — Phase 5 Implementation Report
## Flight Intelligence, Diagnostics & Data Analysis

**Repository**: `C:\dev\qgc\qgroundcontrol-vega` (branch `master`, base commit `85339d38128a75d7e45f2564a2220048132a4650` + uncommitted Phase 1–5 working tree)
**Reference Firmware (read-only)**: `C:\dev\vega-aries-firmware-nidar-2026` (`HEAD afaae987287a86a3068e990573388fc1c58900c7`)
**Phase 5 Status**: Stages 5.1–5.7 implemented and software-verified. Stage 5.8 (Release build + Windows installer) **not executed** — see §7.

---

## 1. Architecture

Phase 5 adds a read-only intelligence layer on top of the Phase 4 telemetry model. `VEGATelemetryModel`
remains the only MAVLink decoder for VEGA ARIES; every Phase 5 component consumes its state and signals.
No second telemetry pipeline, no new recording system, and no new flight capability were introduced.

```
MAVLink (VEGA ARIES)
        │  HEARTBEAT / SYS_STATUS / ATTITUDE / HIGHRES_IMU / GPS_RAW_INT /
        │  GLOBAL_POSITION_INT / RC_CHANNELS / SERVO_OUTPUT_RAW /
        │  NAMED_VALUE_FLOAT / STATUSTEXT
        ▼
VEGATelemetryModel (Phase 3/4, unchanged parser + validity flags + staleness watchdog)
        │  telemetryChanged / healthLogChanged / commandHistoryChanged /
        │  missionStatusChanged / tlogSettingsChanged
        ├──────────────► VEGASessionAnalytics     (Stage 5.1, 1 Hz sampling)
        └──────────────► VEGADiagnosticsModel     (Stages 5.3, 5.4, 5.6)
                                   │
VEGATelemetryLogAnalyzer  ◄────────┘  (Stage 5.5, offline .tlog parser)
        │
        ▼
VEGAAutoPilotPlugin exposes analytics / diagnostics / logAnalyzer to QML
        ▼
VEGAFlightOpsPage.qml (advanced telemetry monitoring, Stage 5.2)
VEGAFlightIntelligencePage.qml (Stages 5.1, 5.3, 5.4, 5.5, 5.6 UI, Stage 5.7 integration)
```

Design invariants:

- **Measured vs calculated.** Measured values come directly from decoded MAVLink fields. Calculated
  values (duration, availability, speed statistics, altitude change) are labelled "calculated" in both
  the C++ summary text and the UI.
- **Validity gating.** Analytics only samples while `linkActive && !telemetryStale`; ground speed requires
  `groundSpeedValid` (fix ≥ 2D and `vel != UINT16_MAX`); altitude uses GNSS MSL only while `absAltValid`
  and otherwise barometric AGL, restarting the range when the source changes so a source switch can never
  look like a climb.
- **No invented measurements.** Airspeed, battery current, state of charge, magnetometer and calibration
  results are presented as explicitly unavailable.
- **No invented faults.** Missing telemetry is classified `Telemetry unavailable`; invalid values are
  `Measurement invalid`; only `SYS_HLTH` and `STATUSTEXT` conditions are `Firmware reported`. Threshold
  excursions that need a human look are `Inspection required`.
- **Bounded memory.** Diagnostics are a fixed set of 9 entries updated in place; events are a 200-entry
  ring; log gaps are capped at 100 entries; analytics keep accumulators only.

---

## 2. Stage implementation summary

| Stage | Scope | Files | Status |
| :--- | :--- | :--- | :--- |
| **5.1 Flight Data Analytics** | Session duration, GNSS ground-speed max/average, altitude range/change, availability, stale periods, calculated session summary | `VEGASessionAnalytics.{h,cc}` (new) | Complete |
| **5.2 Advanced Telemetry Monitoring** | Freshness age badge, link/freshness row, sensor validity badges, GNSS fix quality (fix/sats/HDOP), battery measurement availability, comm counters, explicit unavailable fields | `VEGAFlightOpsPage.qml` | Complete |
| **5.3 Vehicle Health Diagnostics** | 9 categorized diagnostics with id, category, severity (INFO/WARNING/ERROR), description, timestamp, status, evidence classification, overall status | `VEGADiagnosticsModel.{h,cc}` (new) | Complete |
| **5.4 Sensor & GNSS Health** | GNSS fix availability/quality, position/MSL validity, data loss via staleness, IMU/baro/RC/health validity, explicit non-claims | `VEGADiagnosticsModel` + `VEGAFlightIntelligencePage.qml` | Complete |
| **5.5 Telemetry Log Analysis** | Offline `.tlog` summary: counts, duration, VEGA identity, battery trend, ground-speed statistics, altitude range, gaps, fix transitions, truncation/foreign-log handling | `VEGATelemetryLogAnalyzer.{h,cc}` (new) | Complete |
| **5.6 Diagnostic History & Event Timeline** | Chronological bounded event ring with state-transition dedupe (link, staleness, GNSS fix/receiver, battery severity, STATUSTEXT, commands, mission state, log recording) | `VEGADiagnosticsModel` + `VEGAFlightIntelligencePage.qml` | Complete |
| **5.7 Integration & Documentation** | New "Flight Intelligence" navigation section, plugin exposure, CMake registration, unit + UI tests, plan/report documents | `VEGAAutoPilotPlugin.{h,cc}`, `VEGAVehicleConfigView.qml`, `CMakeLists.txt`, `VEGAPluginTest.{h,cc}`, `VEGAVehicleConfigUITest.{h,cc}`, docs | Complete |
| **5.8 Release build & installer** | Release configure/build, `windeployqt` staging, installer, install verification | — | **Not performed** (§7) |

---

## 3. File inventory

### Created

- `src/AutoPilotPlugins/VEGA/VEGASessionAnalytics.h` / `.cc`
- `src/AutoPilotPlugins/VEGA/VEGADiagnosticsModel.h` / `.cc`
- `src/AutoPilotPlugins/VEGA/VEGATelemetryLogAnalyzer.h` / `.cc`
- `src/AutoPilotPlugins/VEGA/VEGAFlightIntelligencePage.qml`
- `docs/VEGA_PHASE_5_IMPLEMENTATION_PLAN.md`
- `docs/VEGA_PHASE_5_IMPLEMENTATION_REPORT.md`
- `docs/VEGA_PHASE_5_TEST_REPORT.md`

### Modified (Phase 5 only)

- `src/AutoPilotPlugins/VEGA/CMakeLists.txt` — new sources and QML page
- `src/AutoPilotPlugins/VEGA/VEGAAutoPilotPlugin.h` / `.cc` — `analytics`, `diagnostics`, `logAnalyzer` properties, `Q_MOC_INCLUDE`s
- `src/AutoPilotPlugins/VEGA/VEGAFlightOpsPage.qml` — "Telemetry Integrity & Availability" card
- `src/AutoPilotPlugins/VEGA/VEGAVehicleConfigView.qml` — `intelligence` navigation entry and state mapping
- `test/AutoPilotPlugins/VEGA/VEGAPluginTest.h` / `.cc` — three Phase 5 unit tests + tlog record helper
- `test/QmlUITests/VEGAVehicleConfigUITest.h` / `.cc` — Phase 5 UI test

`MockLink` was **not** modified in Phase 5: the deterministic VEGA helpers added in Phase 3/4
(`setVegaGnssFix`, `setVegaTelemetrySuspended`, `setVegaBatteryVoltageMv`, `emitVegaStatusText`,
`emitVegaTelemetryBurst`) already provide every input the new tests need.

---

## 4. Data sources, calculations and validity rules

| Value | Source | Rule | Kind |
| :--- | :--- | :--- | :--- |
| Session duration | QGC monotonic clock from first active-link sample | link active | calculated |
| Telemetry availability | stale-flag samples / active samples | link active | calculated |
| Stale periods | `VEGATelemetryModel::telemetryStale` transitions | watchdog (default 3500 ms) | calculated |
| GNSS ground speed max/average | `GPS_RAW_INT.vel` | fix ≥ 2D, `vel != UINT16_MAX` | measured samples, calculated statistics |
| Altitude min/max/change | GNSS MSL while `absAltValid`, else `GLOBAL_POSITION_INT.relative_alt` | source change restarts the range | measured samples, calculated change |
| Battery voltage | `SYS_STATUS.voltage_battery` | `!= UINT16_MAX && >= 500 mV` | measured |
| Log duration / gaps | log record timestamps | gap ≥ 1500 ms | calculated |
| Log battery / speed / altitude trends | recorded `SYS_STATUS`, `GPS_RAW_INT`, `GLOBAL_POSITION_INT` | same validity rules as live | measured samples, calculated statistics |
| VEGA identity in a log | `AUTOPILOT_VERSION.flight_custom_version` | prefix `ARIES` | measured |

Explicitly unavailable and never synthesized: airspeed (`VFR_HUD` not emitted), battery current
(`-1`), state of charge (`255`), magnetometer state, IMU/compass calibration results, GNSS accuracy
beyond the received HDOP.

---

## 5. Diagnostics catalogue

| Identifier | Category | Evidence class | Behaviour |
| :--- | :--- | :--- | :--- |
| `VEGA-TLM-001` | Telemetry | unavailable / inspection / informational | Fresh (`INFO`), stale (`WARNING`), no link (`INFO`, unavailable) |
| `VEGA-TLM-002` | Telemetry | firmware reported | `WARNING` when `errors_comm > 0` or drop rate ≥ 5 % |
| `VEGA-GNSS-001` | GNSS | firmware reported / inspection | No receiver (`WARNING`), no fix (`WARNING`), fix (`INFO`) |
| `VEGA-PWR-001` | Power | invalid / inspection / informational | Invalid measurement (`INFO`), warning (`WARNING`), critical (`ERROR`) |
| `VEGA-PWR-002` | Power | informational / unavailable | Reports whether current and SoC are actually available |
| `VEGA-SEN-001` | Sensors | unavailable / informational | IMU telemetry validity only, explicitly not a calibration result |
| `VEGA-SEN-002` | Sensors | unavailable / informational | Barometer telemetry validity |
| `VEGA-FW-001` | Firmware | firmware reported | `SYS_HLTH` 0/1/≥2 → `INFO`/`WARNING`/`ERROR` |
| `VEGA-FW-002` | Firmware | firmware reported | Newest `STATUSTEXT` severity and text |

Event timeline sources: link established/lost, telemetry stale/recovered, GNSS receiver detected/lost,
GNSS fix acquired/lost, battery normal/warning/critical transitions, `STATUSTEXT`, command results,
mission protocol state changes, and MAVLink `.tlog` recording state (configuration-derived). Repeated
identical state is recorded once; discrete firmware and command events are recorded per occurrence.

---

## 6. Phase 1–4 and generic-firmware integrity

- The Phase 4 flight-operations gating (arming, takeoff, RTL, mode selection, mission upload, Set Home)
  is untouched; the new pages add no command paths and send no MAVLink messages.
- `VEGATelemetryModel`, `VEGACapabilityModel` and `VEGAParameterController` were not modified in Phase 5.
- All Phase 1–4 unit and UI cases still pass (see the test report), including the generic-vehicle stock
  setup view and the Plan View upload restriction.
- `FirmwarePlugin`, `VehicleReadiness` and `VehicleSupports` Phase 4 defaults are unchanged; generic
  firmware regression suites pass.
- `MAVLinkProtocol` (`.tlog` recording), `LogReplayLink` (replay) and `LogViewerController` were not
  modified; Phase 5 only reads existing logs.

---

## 7. Stage 5.8 — Release build and Windows installer (not performed)

This stage was **not executed** in this session:

- No installer tooling is installed on this workstation (Inno Setup `ISCC.exe` is absent from both
  `C:\Program Files\Inno Setup 6` and `C:\Program Files (x86)\Inno Setup 6`).
- A Release configure/build of the full QGC application was not run; only the existing
  `Windows-debug` preset was built and verified.
- `windeployqt` is available at `C:\Qt\6.12.0\msvc2022_64\bin\windeployqt.exe` and would be the
  deployment tool once a Release build exists, but a staged package, installer and clean-environment
  install have not been produced or tested.

Accordingly no executable, package or installer claim is made for Stage 5.8.

---

## 8. Known limitations

1. **No hardware-in-the-loop validation.** All Phase 5 behaviour was verified against firmware source
   and `MockLink` simulation; no physical VEGA ARIES v3.0 controller or external uBlox receiver was attached.
2. **Synchronous log analysis.** `VEGATelemetryLogAnalyzer::analyzeFile()` parses on the GUI thread. Large
   logs block the UI for the duration of the parse (no progress reporting yet).
3. **Sensor health granularity.** `VEGATelemetryModel` collapses `SYS_STATUS` health bits into per-stream
   validity flags, so diagnostics report "telemetry unavailable" for IMU/barometer rather than naming a
   specific unhealthy sensor bit.
4. **Altitude range source switching.** Changing between GNSS MSL and barometric AGL restarts the altitude
   range, so a range spanning a fix loss covers only the samples since the switch.
5. **Recording events are configuration-derived.** QGC exposes `.tlog` recording as settings plus armed
   state; the timeline therefore reports the derived recording state rather than a file-level open/close signal.
6. **Stage 5.8 incomplete** as described in §7.

Hardware validation requirements: bench-test the analytics and diagnostics against a real controller over
UART0/USB with an external uBlox receiver, confirm GNSS fix acquisition/loss transitions, battery-voltage
threshold behaviour, `STATUSTEXT` capture, and analyze a `.tlog` recorded from a live session including a
deliberate link interruption.
