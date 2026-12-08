# VEGA ARIES — Phase 4 Flight Operations & Mission Planning Capability Matrix

**Reference Firmware Repository (Strictly Read-Only)**: `C:\dev\vega-aries-firmware-nidar-2026`
**Firmware `HEAD` Commit**: `afaae987287a86a3068e990573388fc1c58900c7`
**Target Autopilot**: VEGA ARIES v3.0 (`THEJAS32` RV32IM, `MAV_AUTOPILOT_GENERIC`, `MAV_TYPE_QUADROTOR`, `ARIES020`, `0.2.0`)

---

## 1. Stage 0 Checklist — MAVLink Messages

| Message (ID) | Firmware Implementation Evidence | Existing QGC Support | Required VEGA-Specific Changes | Support Status | Limitations |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `HEARTBEAT (0)` | **Emitted** @ `1 Hz` (`comms/mavlink_usb.c:122,479-513`). `base_mode = 0` (`MAV_MODE_FLAG_SAFETY_ARMED` only if `s->armed`), `custom_mode = 0`, `system_status = STANDBY/ACTIVE/CRITICAL`. | `Vehicle::_handleHeartbeat`, `Vehicle::flightMode()`, `VEGATelemetryModel` | Expose `armed`, `baseMode`, `customMode`, `flightModeLabel`, and staleness watchdog in `VEGATelemetryModel`. | **Supported** | `s->armed` stays `0` in `app/main.c`; no selectable flight modes. |
| `SYS_STATUS (1)` | **Emitted** @ `2 Hz` (`mavlink_usb.c:123,515-574`). Sensor health bits, `load`, `voltage_battery` (`>= 500 mV` else `UINT16_MAX`), `current_battery = -1`, `battery_remaining = 255`, `drop_rate_comm`/`errors_comm`. | `VEGACapabilityModel` & `VEGATelemetryModel` direct `SYS_STATUS` parser | Already parsed in Phase 3; surface live voltage, CPU load, and comm stats in Phase 4 dashboard. | **Supported (Partial Fields)** | Current (`-1`) and SoC (`255`) unsupported in stock hardware. |
| `GLOBAL_POSITION_INT (33)` | **Emitted** @ `5 Hz` (`mavlink_usb.c:126,805-823`). `lat/lon = 0` if no fix; `alt` MSL mm if fix else `relative_alt_mm`; `relative_alt` from baro AGL; `vx/vy/vz = 0`; `hdg` cdeg or `UINT16_MAX`. | `Vehicle::_handleGlobalPositionInt`, `VEGATelemetryModel` (`relativeAltM`) | Distinguish GNSS MSL altitude (`absAltValid` only when `gnssFixValid`) vs baro AGL `relativeAltM`; zero velocities never fabricated as climb/airspeed. | **Supported (Partial Fields)** | `vx/vy/vz` always `0`; `alt` mirrors `relative_alt` when no GNSS fix. |
| `ATTITUDE (30)` | **Emitted** from 6-DOF Mahony estimator when `attitude_valid` (`mavlink_usb.c:328-372,586-600`). | `VehicleFactGroup` + `VEGATelemetryModel` | Preserve change-filtered updates on roll/pitch/yaw and rates in Phase 4 dashboard. | **Supported** | Unslotted (`MAV_CMD_SET_MESSAGE_INTERVAL` returns `UNSUPPORTED` for ID `30`). |
| `GPS_RAW_INT (24)` | **Emitted** @ `5 Hz` (`mavlink_usb.c:126,779-803`, `app/main.c:540-567`). `fix_type` `0..3`, `sats` (`255` if undetected), `lat/lon/alt`, `hdop`, `vel` (cm/s), `cog` (`UINT16_MAX` if invalid), `epv = UINT16_MAX`. | `VehicleGPSFactGroup`, `VEGATelemetryModel` | Add explicit `groundSpeedValid`/`groundSpeedMs` (`vel != UINT16_MAX`) and `absAltValid`/`absAltM` gated on `gnssFixValid`. | **Supported** | Requires external uBlox NMEA receiver on UART1 @ `9600` for fix. |
| `VFR_HUD (74)` | **Not emitted** (`mavlink_usb.c:73,110` macro only; `REQUEST_MESSAGE(74)` returns `UNSUPPORTED`). | QGC `VehicleFactGroup` leaves `airSpeed` `NaN` | Expose explicit `airspeedValid = false` (`Unavailable — VFR_HUD not emitted`) in `VEGATelemetryModel`. | **Unsupported** | Airspeed, throttle %, and HUD climb rate unavailable. |
| `COMMAND_LONG (76)` | **Handled** (`mavlink_usb.c:1174-1229,1291-1299`). Accepts `REQUEST_MESSAGE (512)`, `SET_MESSAGE_INTERVAL (511)`, `REQUEST_AUTOPILOT_CAPABILITIES (520)`. Returns `DENIED` for `ARM_DISARM (400)`; `UNSUPPORTED` for others. | `Vehicle::sendMavCommand` / `MavCommandQueue` | Gate unsupported toolbar/FlyView actions cleanly via `VehicleSupports` & `VehicleReadiness`; log all VEGA command ACKs/timeouts in `VEGATelemetryModel`. | **Supported (Query Subset Only)** | No flight-execution commands accepted. |
| `COMMAND_INT (75)` | **Handled** (`mavlink_usb.c:1231-1273,1300-1309`). Maps same subset as `COMMAND_LONG`; `AUTOPILOT_VERSION` advertises `MAV_PROTOCOL_CAPABILITY_COMMAND_INT`. | `Vehicle::sendMavCommandInt` / `MavCommandQueue` | Preserve `COMMAND_INT` capability and track `COMMAND_ACK` responses uniformly. | **Supported (Query Subset Only)** | Positional/guided commands return `UNSUPPORTED`. |
| `COMMAND_ACK (77)` | **Emitted** (`mavlink_usb.c:957-970`) with `command`, `result`, `progress`, `result_param2`, `target_system`, `target_component`. | `Vehicle::_handleCommandAck` / `MavCommandQueue::handleCommandAck` | Subscribe to `Vehicle::mavCommandResult` + raw `COMMAND_ACK` in `VEGATelemetryModel` for unexpected/duplicate ACK tracking and command history. | **Supported** | None. |
| `SET_MODE (11)` | **Not handled** — omitted from `incoming_crc_extra()` (`mavlink_usb.c:231-244`), dropped at RX parser. | `Vehicle::setFlightMode` sends only if `_firmwarePlugin->setFlightMode()` returns `true` | Keep `VEGAFirmwarePlugin::setFlightMode` returning `false` and `flightModes()` empty; never send dead `SET_MODE`. | **Unsupported** | No mode manager exists in firmware. |
| `MISSION_REQUEST (40)` | **Not emitted / not handled** (`mavlink_usb.c:231-244`). | `PlanManager::_handleMissionRequest` | Guard `PlanMasterController` against starting mission upload when `!missionUploadSupported`. | **Unsupported** | Firmware cannot receive mission uploads. |
| `MISSION_REQUEST_INT (51)` | **Not emitted / not handled** (`mavlink_usb.c:231-244`). | `PlanManager::_handleMissionRequest` | Same as above. | **Unsupported** | Firmware cannot receive mission uploads. |
| `MISSION_COUNT (44)` | **TX Only on `MISSION_REQUEST_LIST`** (`count = 0`, `mavlink_usb.c:945-955,1285-1290`). Incoming `MISSION_COUNT` (GCS upload) is dropped. | `PlanManager::_handleMissionCount` | Keep `loadFromVehicle()` (`MISSION_REQUEST_LIST`) enabled for `0`-item readback; disable `Upload` when `!missionUploadSupported`. | **Download-Only (`0` items)** | Upload (`MISSION_COUNT` RX) is unsupported. |
| `MISSION_ITEM (39)` | **Not emitted / not handled** (`mavlink_usb.c:231-244`). | `PlanManager` | Never transmitted for VEGA when upload is gated off. | **Unsupported** | Mission item transfer unimplemented. |
| `MISSION_ITEM_INT (73)` | **Not emitted / not handled** (`mavlink_usb.c:231-244`). | `PlanManager` | Same as above. | **Unsupported** | Mission item transfer unimplemented. |
| `MISSION_ACK (47)` | **Not emitted / not handled** (`mavlink_usb.c:231-244`). | `PlanManager::_handleMissionAck` | Guard `PlanMasterController` upload/clear; verify `PlanManager` handles unexpected/stale `MISSION_ACK` cleanly. | **Unsupported** | Vehicle never sends `MISSION_ACK`. |
| `MISSION_CURRENT (42)` | **Not emitted** anywhere in firmware. | `MissionManager::_handleMissionCurrent` | Track in `VEGATelemetryModel` if ever received; display explicit `Unavailable (no active mission)` state. | **Unsupported** | No onboard mission sequencer. |
| `MISSION_ITEM_REACHED (46)` | **Not emitted** anywhere in firmware. | `MissionManager` | Explicitly state `Unsupported` in VEGA Flight Ops & Plan UI. | **Unsupported** | No onboard mission sequencer. |
| `MISSION_CLEAR_ALL (45)` | **Not handled** — omitted from `incoming_crc_extra()` (`mavlink_usb.c:231-244`). | `PlanManager::removeAll` | Guard `PlanMasterController::removeAllFromVehicle()` for VEGA so Clear only clears local editor or refuses vehicle clear cleanly without timeout hang. | **Unsupported** | Firmware has no mission storage to clear. |

---

## 2. Stage 0 Checklist — Mission Commands & Flight Operations

| Command (`MAV_CMD_*`) | Firmware Implementation Evidence | QGC / VEGA Handling | Support Status |
| :--- | :--- | :--- | :--- |
| `MAV_CMD_NAV_WAYPOINT (16)` | Not handled (`mavlink_usb.c` mission RX only handles empty `MISSION_REQUEST_LIST`) | PlanView offline editing works for `.plan`/`.kml`; upload to VEGA blocked cleanly with notice. | **Unsupported on Vehicle** |
| `MAV_CMD_NAV_TAKEOFF (22)` | Falls into `default` -> `MAV_RESULT_UNSUPPORTED` (`mavlink_usb.c:1226-1228`) | `TakeoffVehicleCapability`/`GuidedTakeoffCapability` remain `false`; FlyView/VEGA Ops hide/disable takeoff. | **Unsupported** |
| `MAV_CMD_NAV_LAND (21)` | Falls into `default` -> `MAV_RESULT_UNSUPPORTED` (`mavlink_usb.c:1226-1228`) | `GuidedModeCapability` remains `false`; FlyView/VEGA Ops disable land command. | **Unsupported** |
| `MAV_CMD_NAV_RETURN_TO_LAUNCH (20)` | Falls into `default` -> `MAV_RESULT_UNSUPPORTED` (`mavlink_usb.c:1226-1228`) | `rtlFlightMode()` empty; FlyView/VEGA Ops disable RTL command. | **Unsupported** |
| `MAV_CMD_DO_CHANGE_SPEED (178)` | Falls into `default` -> `MAV_RESULT_UNSUPPORTED` (`mavlink_usb.c:1226-1228`) | `mulirotorSpeedLimitsAvailable` `false`; guided speed action hidden/disabled. | **Unsupported** |
| `MAV_CMD_COMPONENT_ARM_DISARM (400)` | Explicit `MAV_RESULT_DENIED` (`mavlink_usb.c:1214-1216,1263-1264`) | `VEGAFirmwarePlugin::supportsArming()` returns `false`; `VehicleReadiness::canArm = false`; toolbar arm gated cleanly. | **Denied by Firmware** |
| `MAV_CMD_DO_SET_MODE (176)` | Explicit `MAV_RESULT_UNSUPPORTED` (`mavlink_usb.c:1217-1219,1265-1270`) | `MAV_CMD_DO_SET_MODE_is_supported()` returns `false`; `SetFlightModeCapability` `false`. | **Unsupported** |
| `MAV_CMD_DO_SET_HOME (179)` | Explicit `MAV_RESULT_UNSUPPORTED` (`mavlink_usb.c:1220-1222`) | `VEGAFirmwarePlugin::supportsSetHome()` returns `false`; `GuidedActionsController` hides Set Home. | **Unsupported** |
| `MAV_CMD_REQUEST_MESSAGE (512)` | Handles `{0,1,2,24,26,27,30,33,35,36,65,105,148}` (`mavlink_usb.c:1184-1194`) | Supported for telemetry/version refresh & protocol diagnostics in VEGA Flight Ops. | **Supported** |
| `MAV_CMD_SET_MESSAGE_INTERVAL (511)` | Handles slotted IDs `{0,1,2,24,26,27,33,35,36,65,105,251}` (`mavlink_usb.c:1195-1203`) | Handled natively by QGC `MessageIntervalManager`. | **Supported (Slotted IDs)** |
| `MAV_CMD_REQUEST_AUTOPILOT_CAPABILITIES (520)` | Emits `AUTOPILOT_VERSION` (`mavlink_usb.c:1204-1210`) | Supported natively on connect and via VEGA protocol probes. | **Supported** |

---

## 3. Summary of QGC Integration Strategy (Phase 4)

1. **Telemetry & Logging**: QGC automatically records raw MAVLink `.tlog` files via `MAVLinkProtocol`, captures `STATUSTEXT` events, and processes all VEGA sensor/health streams. Phase 4 expands `VEGATelemetryModel` with `armed`, `flightModeLabel`, `airspeedValid=false`, `groundSpeedValid`/`groundSpeedMs`, `absAltValid`/`absAltM`, stale-telemetry watchdog timer, `Vehicle::mavCommandResult` / `PlanManager` tracking, and `.tlog` configuration visibility (`telemetrySave` + `telemetrySaveNotArmed`).
2. **Flight Operations & Mode Gating**: `VEGAFirmwarePlugin` + `VehicleSupports` + `VehicleReadiness` prevent QGC FlyView and Toolbar from advertising unimplemented Arm/Takeoff/Land/RTL/Set-Home/Mode-Select controls while displaying live `PreFlight`/`Armed` status, honest unavailable diagnostics, and protocol command history.
3. **Plan View Compatibility**: `PlanMasterController` + `PlanToolBarIndicators` keep offline `.plan`/`.kml` editing and empty `MISSION_REQUEST_LIST` download working while cleanly disabling `Upload` / `MISSION_CLEAR_ALL` for VEGA instead of timing out in `PlanManager`.

---

## 4. Phase 4 Verification Notes

This matrix is derived from read-only source inspection of the reference firmware at `HEAD afaae987287a86a3068e990573388fc1c58900c7`. The firmware working tree already contained uncommitted modifications when inspected and was not changed by QGC verification.

### 4.1 Confirmed Receive Whitelist

`incoming_crc_extra()` in `comms/mavlink_usb.c` accepts only:

- `PARAM_*` messages
- `COMMAND_INT (75)` and `COMMAND_LONG (76)`
- `MISSION_REQUEST_LIST (43)`

`MISSION_REQUEST_LIST` is answered with `MISSION_COUNT (44) = 0` via `send_empty_mission_count()`. No other mission message is parsed or emitted.

### 4.2 Confirmed Command Results

| Probe | Firmware Response | QGC Phase 4 Handling |
| :--- | :--- | :--- |
| `MAV_CMD_COMPONENT_ARM_DISARM (400)` | `MAV_RESULT_DENIED` | Arm/Force Arm hidden; readiness reports not armable; command history records `DENIED` |
| `MAV_CMD_DO_SET_MODE (176)` | `MAV_RESULT_UNSUPPORTED` | No mode list, `setFlightMode` refused, mode selector read-only |
| `MAV_CMD_DO_SET_HOME (179)` | `MAV_RESULT_UNSUPPORTED` | Set Home hidden via `supports.setHome == false` |
| `MAV_CMD_NAV_TAKEOFF (22)` / `NAV_LAND (21)` / `NAV_RETURN_TO_LAUNCH (20)` | `MAV_RESULT_UNSUPPORTED` | Takeoff/Land/RTL controls disabled or hidden |
| `MAV_CMD_REQUEST_AUTOPILOT_CAPABILITIES (520)` | `AUTOPILOT_VERSION` | Supported; query button records `ACCEPTED` |
| `MAV_CMD_REQUEST_MESSAGE (512)` | Handled for the slotted telemetry set | Supported; retry/timeout reflected in command history |
| `MAV_CMD_SET_MESSAGE_INTERVAL (511)` | Handled for the slotted telemetry set | Supported |
| Mission upload (`MISSION_COUNT`/`MISSION_ITEM*`/`MISSION_ACK` RX) | Dropped | Upload disabled and refused before transmission |
| Mission clear (`MISSION_CLEAR_ALL (45)`) | Not handled | Local editor clear only; no vehicle transfer |

### 4.3 Telemetry Limits Reflected in QGC

- `VFR_HUD (74)` is not emitted: `airspeedValid` stays `false`; no throttle or climb-rate display.
- `GLOBAL_POSITION_INT` velocities are always zero: climb/ground speed are not fabricated; GNSS ground speed comes from `GPS_RAW_INT.vel` and requires a valid fix.
- MSL altitude (`absAltM`) and ground speed are valid only with a GNSS fix; barometric AGL (`relativeAltM`) remains available without one.
- GNSS requires an external uBlox receiver on UART1 (`9600`); no fix means no coordinates, MSL altitude, or ground speed.
- `SYS_STATUS` is the primary battery source (`voltage_battery >= 500 mV`, else `UINT16_MAX`); current (`-1`) and remaining (`255`) are unsupported and shown as unavailable.

### 4.4 Hardware Status

No physical VEGA ARIES v3.0 controller was attached during Phase 4 verification. The matrix and the QGC gating were validated against firmware source and `MockLink` simulation only; bench validation over UART0/USB with a real GNSS receiver remains outstanding.
