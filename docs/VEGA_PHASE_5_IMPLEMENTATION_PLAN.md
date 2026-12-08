# VEGA ARIES — Phase 5 Implementation Plan
## Flight Intelligence, Diagnostics & Data Analysis

**Repository**: `C:\dev\qgc\qgroundcontrol-vega` (branch `master`, uncommitted Phase 1–4 working tree preserved)
**Reference Firmware (read-only)**: `C:\dev\vega-aries-firmware-nidar-2026` (`HEAD afaae987287a86a3068e990573388fc1c58900c7`)
**Baseline**: Phase 1–4 complete in the working tree. Phase 5 starts from that state without reset, revert or overwrite.

---

## 1. Existing architecture inspected before planning

| Area | File(s) | Finding |
| :--- | :--- | :--- |
| Live telemetry | `src/AutoPilotPlugins/VEGA/VEGATelemetryModel.{h,cc}` | Single MAVLink parser for VEGA streams (HEARTBEAT, SYS_STATUS, ATTITUDE, HIGHRES_IMU, SCALED_IMU, GPS_RAW_INT, GLOBAL_POSITION_INT, RC_CHANNELS, SERVO_OUTPUT_RAW, NAMED_VALUE_FLOAT, STATUSTEXT) with validity flags, staleness watchdog, command history and mission sync state. **All Phase 5 features consume this model; no second MAVLink pipeline is created.** |
| Capability model | `VEGACapabilityModel.{h,cc}` | Evidence-based subsystem states from the same messages and RAM parameters. Phase 5 reads, never duplicates. |
| Setup shell | `VEGAVehicleConfigView.qml` | Left navigation rail + `Loader`; each page receives `activeVehicle`, `capabilities`, `telemetry`, `parameterController` bindings. |
| Flight Ops page | `VEGAFlightOpsPage.qml` | Phase 4 dashboard; Phase 5 extends it with advanced telemetry monitoring. |
| Test support | `MockLink.{h,cc}` | Deterministic VEGA helpers already exist: `setVegaGnssFix`, `setVegaTelemetrySuspended`, `emitVegaTelemetryBurst`, `setVegaBatteryVoltageMv`, `emitVegaStatusText`, ACK/mission fault injection. |
| Telemetry recording | `src/Comms/MAVLinkProtocol.cc` | Native `.tlog`: big-endian `quint64` microsecond timestamp followed by the serialized MAVLink packet, one record per message. Phase 5 does **not** add a recording system. |
| Telemetry replay | `src/Comms/LogReplayLink.{h,cc}` | Existing playback link; Phase 5 does not modify it. |
| Log analysis UI | `src/AnalyzeView/LogViewer/*` | Generic `.tlog`/`.bin`/`.ulg` viewer already exists. Phase 5 adds a VEGA-specific **summary** analyzer, not a competing viewer. |

---

## 2. Design principles for Phase 5

1. **One pipeline.** `VEGATelemetryModel` remains the only MAVLink decoder for VEGA. Analytics, diagnostics and the event timeline are consumers.
2. **Measured vs calculated.** Every derived number is labelled as calculated and carries the measurement it came from. GNSS ground speed is never called airspeed.
3. **No invented data.** Missing, invalid and stale inputs never contribute to a statistic. Unsupported measurements (airspeed, current, state of charge, magnetometer, calibration results) are shown as explicitly unavailable.
4. **No fabricated faults.** A missing packet is reported as *telemetry unavailable*, never as a hardware fault. Only firmware-reported `SYS_HLTH`/`STATUSTEXT` conditions map to WARNING/ERROR.
5. **Bounded memory.** Ring buffers with fixed caps (events 200, diagnostics fixed set, gap list 100); state transitions recorded once.
6. **No new flight capability.** Arming, takeoff, RTL, mode changes, mission upload and Set Home stay gated exactly as in Phase 4.

---

## 3. Stages and file-level changes

### Stage 5.1 — Flight Data Analytics
**New**: `VEGASessionAnalytics.{h,cc}`

- Consumes `VEGATelemetryModel` at 1 Hz while the link is active; samples only when `linkActive && !telemetryStale`.
- Tracks: session start/duration, sample counts, telemetry availability percentage, stale periods (count, total, longest), GNSS ground speed samples (max/average, only when `groundSpeedValid`), altitude samples (min/max/delta from GNSS MSL when valid, otherwise barometric AGL — the source is reported and accumulation restarts if the source changes).
- `resetSession()` restarts accumulation; `summaryText` composes a human-readable session summary marking each value as measured or calculated and naming unavailable fields.

### Stage 5.2 — Advanced Telemetry Monitoring
**Modified**: `VEGAFlightOpsPage.qml`

- Adds a "Telemetry Integrity & Availability" card: freshness age, link state, per-message validity badges (attitude, IMU, barometer, GNSS, RC, servo, health NVFs), GNSS fix quality and satellite count, battery voltage/current/SoC availability, comm error/drop counters, explicit "Unavailable" rows for airspeed, current, SoC, magnetometer and calibration results.

### Stage 5.3 — Vehicle Health Diagnostics
**New**: `VEGADiagnosticsModel.{h,cc}`

- Fixed diagnostic set with stable identifiers, category, severity (`INFO`/`WARNING`/`ERROR`), description, timestamp, current status and a *classification* that distinguishes firmware-reported fault, telemetry unavailable, measurement invalid and inspection-required.
- Diagnostics: telemetry freshness, communication quality, GNSS fix, battery voltage, battery current/SoC availability, IMU telemetry, barometer telemetry, firmware `SYS_HLTH`, firmware `STATUSTEXT`.
- Aggregated overall status derived from the worst active severity.

### Stage 5.4 — Sensor Health & GNSS Analysis
**New**: diagnostic categories + `VEGAFlightIntelligencePage.qml` section

- GNSS fix availability and quality (fix type, satellites, HDOP, position/MSL validity), GNSS data-loss detection via staleness, GNSS receiver-detected state.
- Sensor availability/validity for IMU, barometer, RC and health NVFs.
- Explicit non-claims: no IMU calibration result, compass health, or GPS accuracy is synthesized when the firmware does not provide it.
- Existing sensor configuration pages untouched.

### Stage 5.5 — Telemetry Log Analysis
**New**: `VEGATelemetryLogAnalyzer.{h,cc}`

- Reads existing QGC `.tlog` files (native format above) synchronously with an allocated MAVLink channel and reports: message counts, duration, VEGA identity (`AUTOPILOT_VERSION` custom version), GNSS fix transitions, GNSS ground-speed statistics, GNSS MSL / baro AGL altitude range, battery voltage range, communication gaps above a threshold with their offsets, `STATUSTEXT` count and last text.
- Handles truncated files, empty files, foreign logs and non-monotonic timestamps by reporting an explicit limitation instead of guessing.
- No second recording system; `MAVLinkProtocol`, `LogReplayLink` and `LogViewerController` are unchanged.

### Stage 5.6 — Diagnostic History & Event Timeline
**New** (inside `VEGADiagnosticsModel`)

- Ascending chronological event ring (200 entries) with timestamp, category, severity and description.
- Events: session start/end, link connected/lost, telemetry stale/recovered, GNSS fix acquired/lost, GNSS receiver detected/lost, battery normal/warning/critical transitions, firmware `STATUSTEXT`, command results, mission sync state changes, MAVLink log recording state changes.
- Deduplication by state key; bounded memory.

### Stage 5.7 — Integration, Testing & Documentation
**Modified**: `VEGAAutoPilotPlugin.{h,cc}`, `VEGAVehicleConfigView.qml`, `CMakeLists.txt`, `VEGAPluginTest.{h,cc}`, `VEGAVehicleConfigUITest.{h,cc}`

- New `intelligence` navigation section ("Flight Intelligence") hosted by `VEGAFlightIntelligencePage.qml`; plugin exposes `analytics`, `diagnostics`, `logAnalyzer`.
- Unit tests: analytics validity rules, diagnostics severities/transitions/dedupe, event ordering, `.tlog` parsing (valid, gap, truncated, foreign).
- UI test: Flight Intelligence section renders, analytics values appear after a telemetry burst, diagnostics and timeline populate, log analysis reports an error for an unsupported file.
- `MockLink` extended only if a test needs an input it cannot already produce.
- Documents: this plan, `VEGA_PHASE_5_IMPLEMENTATION_REPORT.md`, `VEGA_PHASE_5_TEST_REPORT.md`.

### Stage 5.8 — Windows Release Build & Installer
Release configure/build of `QGroundControl.exe`, dependency collection with `windeployqt`, installer packaging and install/launch verification are tracked separately in the implementation report. No installer tooling is present on this workstation (no Inno Setup), so this stage is reported with its actual outcome rather than assumed complete.

---

## 4. Data sources and validity rules

| Quantity | Source message | Validity rule | Classification |
| :--- | :--- | :--- | :--- |
| GNSS ground speed | `GPS_RAW_INT.vel` | `fix_type >= 2D` and `vel != UINT16_MAX` | measured |
| GNSS MSL altitude | `GPS_RAW_INT.alt`, `GLOBAL_POSITION_INT.alt` | `fix_type >= 2D` | measured |
| Barometric AGL | `GLOBAL_POSITION_INT.relative_alt` | message received | measured |
| Battery voltage | `SYS_STATUS.voltage_battery` | `!= UINT16_MAX` and `>= 500 mV` | measured |
| Battery current / SoC | `SYS_STATUS.current_battery`, `battery_remaining` | firmware sends `-1` / `255` | unavailable |
| Session duration | QGC monotonic clock | link active | calculated |
| Maximum/average speed | derived from valid GNSS samples | samples > 0 | calculated |
| Altitude delta | derived from valid altitude samples | samples > 0 and same source | calculated |
| Telemetry availability | stale-flag samples / active samples | link active | calculated |
| Airspeed | `VFR_HUD` (not emitted) | never | unavailable |

---

## 5. Execution order

1. Stage 5.1 → build → unit test.
2. Stage 5.3/5.6 (same model) → build → unit test.
3. Stage 5.5 → build → unit test with synthetic `.tlog`.
4. Stage 5.2/5.4/5.7 QML + navigation → build → UI test.
5. Documentation and verification report with exact commands and exit codes.
6. Stage 5.8 release/installer attempted and reported honestly.

Phase 6 is not started.
