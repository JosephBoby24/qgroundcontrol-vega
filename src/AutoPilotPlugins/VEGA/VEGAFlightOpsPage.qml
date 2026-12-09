import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaFlightOps_root"

    property var activeVehicle: null
    property var capabilities: null
    property var telemetry: null

    readonly property bool _hasCaps: capabilities !== null
    readonly property bool _hasTelemetry: telemetry !== null
    readonly property bool _linkLive: _hasTelemetry && telemetry.linkActive && !telemetry.telemetryStale

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Flight Operations & Telemetry Dashboard")
        description: qsTr("Live flight telemetry, read-only mode & arming state, MAVLink command reliability, mission protocol compatibility, and telemetry logging status.")
        capabilityState: {
            if (!root._hasTelemetry || !root.telemetry.linkActive) {
                return VEGACapabilityModel.Unknown
            }
            if (root.telemetry.telemetryStale) {
                return VEGACapabilityModel.NotYetVerified
            }
            return VEGACapabilityModel.Connected
        }
    }

    VEGAPhaseNoticeBanner {
        objectName: "vegaFlightOps_safetyBanner"
        Layout.fillWidth: true
        tagLabel: qsTr("Monitor-Only")
        title: qsTr("Monitor-Only Operations — No Actuator or Auto-Flight Path")
        message: qsTr("VEGA ARIES ARIES020 has no actuator mixer or onboard mission sequencer. Arming returns DENIED, flight commands return UNSUPPORTED, and mission upload is disabled. Only verified query commands and empty MISSION_REQUEST_LIST sync are supported.")
        accentColor: VEGATheme.warning
    }

    // 1. Live Flight Telemetry Dashboard
    VEGACard {
        objectName: "vegaFlightOps_dashboardCard"
        Layout.fillWidth: true
        title: qsTr("Live Telemetry Dashboard")
        subtitle: qsTr("Direct HEARTBEAT, SYS_STATUS, ATTITUDE, HIGHRES_IMU, GPS_RAW_INT, and GLOBAL_POSITION_INT feeds")
        showBadge: true
        badgeState: {
            if (!root._hasTelemetry || !root.telemetry.linkActive) {
                return VEGACapabilityModel.Unknown
            }
            return root.telemetry.telemetryStale ? VEGACapabilityModel.NotYetVerified : VEGACapabilityModel.Available
        }
        badgeLabel: {
            if (!root._hasTelemetry || !root.telemetry.linkActive) {
                return qsTr("Link Inactive")
            }
            return root.telemetry.telemetryStale ? qsTr("Stale Telemetry") : qsTr("Live")
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_modeArmedRow"
            label: qsTr("Flight Mode & Arm State")
            value: {
                if (!root._hasTelemetry || !root.telemetry.linkActive) {
                    return qsTr("Unavailable")
                }
                const mode = root.telemetry.flightModeLabel !== "" ? root.telemetry.flightModeLabel : qsTr("PreFlight")
                const armText = root.telemetry.armed ? qsTr("Armed") : qsTr("Disarmed")
                return qsTr("%1 · %2").arg(mode).arg(armText)
            }
            valueColor: (root._hasTelemetry && root.telemetry.armed) ? VEGATheme.warning : VEGATheme.accent
            detail: qsTr("Read-only HEARTBEAT state; MAV_CMD_DO_SET_MODE returns UNSUPPORTED and ARM_DISARM returns DENIED")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_attitudeRow"
            label: qsTr("Attitude (Roll / Pitch / Yaw)")
            value: (root._hasTelemetry && root.telemetry.attitudeValid)
                       ? qsTr("R %1° · P %2° · Y %3°")
                             .arg(root.telemetry.rollDeg.toFixed(1))
                             .arg(root.telemetry.pitchDeg.toFixed(1))
                             .arg(root.telemetry.yawDeg.toFixed(1))
                       : qsTr("Unavailable")
            detail: qsTr("6-DOF Mahony estimator (ATTITUDE)")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_altitudeRow"
            label: qsTr("Relative / Absolute Altitude")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                const relStr = root.telemetry.relativeAltValid
                                   ? qsTr("%1 m AGL").arg(root.telemetry.relativeAltM.toFixed(2))
                                   : qsTr("AGL Unavailable")
                const absStr = root.telemetry.absAltValid
                                   ? qsTr("%1 m MSL").arg(root.telemetry.absAltM.toFixed(2))
                                   : qsTr("MSL Unavailable")
                return qsTr("%1 · %2").arg(relStr).arg(absStr)
            }
            detail: qsTr("AGL from BMP180 barometer; MSL requires valid 2D/3D GNSS fix")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_speedRow"
            label: qsTr("Ground Speed & Airspeed")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                const gsStr = root.telemetry.groundSpeedValid
                                  ? qsTr("GS %1 m/s").arg(root.telemetry.groundSpeedMs.toFixed(2))
                                  : qsTr("GS Unavailable")
                const asStr = root.telemetry.airspeedValid
                                  ? qsTr("AS %1 m/s").arg(root.telemetry.airspeedMs.toFixed(2))
                                  : qsTr("AS Unavailable")
                return qsTr("%1 · %2").arg(gsStr).arg(asStr)
            }
            detail: qsTr("Ground speed from GPS_RAW_INT.vel when fixed; VFR_HUD airspeed is not emitted by firmware")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_gnssRow"
            label: qsTr("GNSS Fix / Satellites / Position")
            value: {
                if (!root._hasTelemetry || !root.telemetry.gnssTelemetryValid) {
                    return qsTr("Unavailable")
                }
                if (!root.telemetry.gnssDetected) {
                    return qsTr("No GNSS Receiver")
                }
                const sats = root.telemetry.gnssSatellites >= 0 ? String(root.telemetry.gnssSatellites) : qsTr("--")
                if (!root.telemetry.gnssFixValid) {
                    return qsTr("%1 · %2 sats").arg(root.telemetry.gnssFixLabel).arg(sats)
                }
                return qsTr("%1 · %2 sats (%3, %4)")
                    .arg(root.telemetry.gnssFixLabel)
                    .arg(sats)
                    .arg(root.telemetry.gnssLat.toFixed(5))
                    .arg(root.telemetry.gnssLon.toFixed(5))
            }
            detail: qsTr("uBlox NMEA-0183 UART1 receiver")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_powerRow"
            label: qsTr("Battery & System Health")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                const voltStr = root.telemetry.batteryVoltageValid
                                    ? qsTr("%1 V").arg(root.telemetry.batteryVoltageV.toFixed(2))
                                    : qsTr("Voltage Unavailable")
                const hlthStr = root.telemetry.sysHealthValid
                                    ? root.telemetry.sysHealthLabel
                                    : root.telemetry.systemStatusLabel
                return qsTr("%1 · Current/SoC Unsupported · Health: %2").arg(voltStr).arg(hlthStr)
            }
            detail: root._hasTelemetry && root.telemetry.linkActive
                        ? (root.telemetry.telemetryStale
                               ? qsTr("Telemetry Stale — no periodic HEARTBEAT/SYS_STATUS received within timeout")
                               : qsTr("Link Active · Comm errors %1 · Drop %2%")
                                     .arg(root.telemetry.commErrors)
                                     .arg(root.telemetry.commDropRatePct.toFixed(2)))
                        : qsTr("Link Inactive")
            showDivider: false
        }
    }

    // 2. Telemetry Integrity & Availability (Phase 5 advanced monitoring)
    VEGACard {
        objectName: "vegaFlightOps_integrityCard"
        Layout.fillWidth: true
        title: qsTr("Telemetry Integrity & Availability")
        subtitle: qsTr("Freshness, per-message validity, GNSS fix quality, and explicitly unavailable measurements")
        showBadge: true
        badgeState: {
            if (!root._hasTelemetry || !root._linkLive) {
                return VEGACapabilityModel.Unknown
            }
            return VEGACapabilityModel.Available
        }
        badgeLabel: {
            if (!root._hasTelemetry || !root._linkLive) {
                return qsTr("No Fresh Stream")
            }
            return qsTr("%1 ms").arg(root.telemetry.telemetryAgeMs)
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_linkFreshnessRow"
            label: qsTr("Link & Freshness")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                if (!root.telemetry.linkActive) {
                    return qsTr("Link inactive")
                }
                const age = root.telemetry.telemetryAgeMs
                const ageText = age >= 0 ? qsTr("last message %1 ms ago").arg(age) : qsTr("no message yet")
                return root.telemetry.telemetryStale ? qsTr("Stale · %1").arg(ageText)
                                                     : qsTr("Fresh · %1").arg(ageText)
            }
            valueColor: (root._hasTelemetry && root._linkLive) ? VEGATheme.success : VEGATheme.warning
            detail: qsTr("Freshness watchdog runs on the shared telemetry model; a live link with a suspended stream is reported as stale, not disconnected")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_sensorValidityRow"
            label: qsTr("Sensor Validity")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                return qsTr("Attitude %1 · IMU %2 · Baro %3 · RC %4 · Servo %5 · Health %6")
                    .arg(root.telemetry.attitudeValid ? qsTr("valid") : qsTr("unavailable"))
                    .arg(root.telemetry.imuTelemetryValid || root.telemetry.scaledImuValid ? qsTr("valid") : qsTr("unavailable"))
                    .arg(root.telemetry.baroTelemetryValid ? qsTr("valid") : qsTr("unavailable"))
                    .arg(root.telemetry.rcTelemetryValid ? qsTr("valid") : qsTr("unavailable"))
                    .arg(root.telemetry.servoTelemetryValid ? qsTr("valid") : qsTr("unavailable"))
                    .arg(root.telemetry.healthMetricsValid ? qsTr("valid") : qsTr("unavailable"))
            }
            detail: qsTr("Validity reflects received MAVLink fields only; it is not a calibration or hardware-health result")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_fixQualityRow"
            label: qsTr("GNSS Fix Quality")
            value: {
                if (!root._hasTelemetry || !root.telemetry.gnssTelemetryValid) {
                    return qsTr("Unavailable")
                }
                if (!root.telemetry.gnssDetected) {
                    return qsTr("No receiver detected")
                }
                const sats = root.telemetry.gnssSatellites >= 0 ? String(root.telemetry.gnssSatellites) : qsTr("--")
                const hdop = isNaN(root.telemetry.gnssHdop) ? qsTr("HDOP unavailable")
                                                            : qsTr("HDOP %1").arg(root.telemetry.gnssHdop.toFixed(2))
                return qsTr("%1 · %2 satellites · %3").arg(root.telemetry.gnssFixLabel).arg(sats).arg(hdop)
            }
            detail: qsTr("Fix type, satellite count, and HDOP as reported by GPS_RAW_INT")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_batteryMeasurementsRow"
            label: qsTr("Battery Measurements")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                const volt = root.telemetry.batteryVoltageValid
                                 ? qsTr("%1 V").arg(root.telemetry.batteryVoltageV.toFixed(2))
                                 : qsTr("Voltage unavailable")
                const current = root.telemetry.batteryCurrentValid
                                    ? qsTr("%1 A").arg(root.telemetry.batteryCurrentA.toFixed(2))
                                    : qsTr("Current unsupported")
                const soc = root.telemetry.batteryRemainingValid
                                ? qsTr("%1 %").arg(root.telemetry.batteryRemainingPct)
                                : qsTr("SoC unsupported")
                return qsTr("%1 · %2 · %3").arg(volt).arg(current).arg(soc)
            }
            detail: qsTr("SYS_STATUS voltage only; firmware sends current -1 and remaining 255")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_commStatsRow"
            label: qsTr("Communication Status")
            value: {
                if (!root._hasTelemetry || !root.telemetry.sysStatusValid) {
                    return qsTr("Unavailable")
                }
                return qsTr("Errors %1 · Drop %2 % · CPU %3 %")
                    .arg(root.telemetry.commErrors)
                    .arg(root.telemetry.commDropRatePct.toFixed(2))
                    .arg(root.telemetry.cpuLoadPct.toFixed(1))
            }
            detail: qsTr("Firmware-reported SYS_STATUS counters; telemetry interruptions are also tracked by the freshness watchdog")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_unavailableFieldsRow"
            label: qsTr("Explicitly Unavailable Fields")
            value: qsTr("Airspeed · Throttle · Climb rate · Battery current · State of charge")
            valueColor: VEGATheme.muted
            detail: qsTr("VFR_HUD is not emitted by VEGA firmware, so these fields are never estimated")
            showDivider: false
        }
    }

    // 3. Flight Operations Gating & Protocol Probes
    VEGACard {
        objectName: "vegaFlightOps_commandsCard"
        Layout.fillWidth: true
        title: qsTr("Flight Operations & Protocol Probes")
        subtitle: qsTr("Actuator flight commands are disabled cleanly; safe MAVLink queries remain active")

        Flow {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCButton {
                objectName: "vegaFlightOps_btnArm"
                text: qsTr("Arm (Denied)")
                enabled: false
            }

            QGCButton {
                objectName: "vegaFlightOps_btnDisarm"
                text: qsTr("Disarm (Denied)")
                enabled: false
            }

            QGCButton {
                objectName: "vegaFlightOps_btnTakeoff"
                text: qsTr("Takeoff (Unsupported)")
                enabled: false
            }

            QGCButton {
                objectName: "vegaFlightOps_btnLand"
                text: qsTr("Land (Unsupported)")
                enabled: false
            }

            QGCButton {
                objectName: "vegaFlightOps_btnRtl"
                text: qsTr("Return Home (Unsupported)")
                enabled: false
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCButton {
                objectName: "vegaFlightOps_btnQueryVersion"
                text: qsTr("Query AUTOPILOT_VERSION")
                enabled: root._hasTelemetry && root.telemetry.linkActive
                onClicked: {
                    if (root.telemetry) {
                        root.telemetry.requestAutopilotCapabilities()
                    }
                }
            }

            QGCButton {
                objectName: "vegaFlightOps_btnQuerySysStatus"
                text: qsTr("Request SYS_STATUS")
                enabled: root._hasTelemetry && root.telemetry.linkActive
                onClicked: {
                    if (root.telemetry) {
                        root.telemetry.requestTelemetrySnapshot(1)
                    }
                }
            }

            QGCButton {
                objectName: "vegaFlightOps_btnDownloadMission"
                text: qsTr("Sync Mission Count")
                enabled: root._hasTelemetry && root.telemetry.linkActive
                onClicked: {
                    if (root.telemetry) {
                        root.telemetry.refreshMissionFromVehicle()
                    }
                }
            }
        }
    }

    // 4. Mission Compatibility & Flight Logging Status
    VEGACard {
        objectName: "vegaFlightOps_missionLogCard"
        Layout.fillWidth: true
        title: qsTr("Mission Protocol Compatibility & Telemetry Logging")
        subtitle: qsTr("Download-only MISSION_REQUEST_LIST support and QGC .tlog recording configuration")
        showBadge: true
        badgeState: VEGACapabilityModel.Unsupported
        badgeLabel: qsTr("Upload Unsupported")

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_missionStatusRow"
            label: qsTr("Vehicle Mission Protocol")
            value: root._hasTelemetry
                       ? qsTr("%1 (Items: %2)").arg(root.telemetry.missionSyncStatus).arg(root.telemetry.missionItemCount)
                       : qsTr("Unavailable")
            detail: root._hasTelemetry && root.telemetry.missionLastError !== ""
                        ? root.telemetry.missionLastError
                        : qsTr("MISSION_REQUEST_LIST returns MISSION_COUNT(0); MISSION_COUNT/ITEM upload and MISSION_CLEAR_ALL are unsupported by firmware")
            showDivider: true
        }

        VEGAKeyValueRow {
            objectName: "vegaFlightOps_tlogStatusRow"
            label: qsTr("QGC MAVLink .tlog Recording")
            value: root._hasTelemetry ? root.telemetry.tlogStatusLabel : qsTr("Unavailable")
            detail: qsTr("Native QGC MAVLinkProtocol records raw VEGA streams; STATUSTEXT diagnostics also captured in Safety log")
            showDivider: false
        }
    }

    // 5. Command Result & Reliability History
    VEGACard {
        objectName: "vegaFlightOps_historyCard"
        Layout.fillWidth: true
        title: qsTr("MAVLink Command Result History")
        subtitle: qsTr("Recent COMMAND_ACK, timeout, retry, and duplicate-command diagnostics")

        RowLayout {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCLabel {
                objectName: "vegaFlightOps_historyCountLabel"
                Layout.fillWidth: true
                text: root._hasTelemetry
                          ? qsTr("%1 command result(s) · Unexpected/duplicate: %2")
                                .arg(root.telemetry.commandHistoryCount)
                                .arg(root.telemetry.unexpectedAckCount)
                          : qsTr("No telemetry model")
                color: VEGATheme.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize
            }

            QGCButton {
                objectName: "vegaFlightOps_clearHistoryBtn"
                text: qsTr("Clear")
                enabled: root._hasTelemetry && (root.telemetry.commandHistoryCount > 0 || root.telemetry.unexpectedAckCount > 0)
                onClicked: {
                    if (root.telemetry) {
                        root.telemetry.clearCommandHistory()
                    }
                }
            }
        }

        ColumnLayout {
            objectName: "vegaFlightOps_historyList"
            Layout.fillWidth: true
            spacing: VEGATheme.cardBodySpacing * 0.8

            QGCLabel {
                Layout.fillWidth: true
                visible: !root._hasTelemetry || root.telemetry.commandHistoryCount === 0
                text: qsTr("No VEGA MAV_CMD command results recorded in this session.")
                color: VEGATheme.muted
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: root._hasTelemetry ? root.telemetry.commandHistory : []

                Rectangle {
                    id: cmdCard
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: cmdCol.implicitHeight + VEGATheme.cardHeaderPaddingV
                    color: VEGATheme.bgInset
                    border.width: 1
                    border.color: VEGATheme.borderDivider
                    radius: 2

                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: 2
                        color: cmdCard.modelData.isError ? VEGATheme.warning : VEGATheme.success
                    }

                    ColumnLayout {
                        id: cmdCol
                        anchors.fill: parent
                        anchors.leftMargin: VEGATheme.cardPadding * 0.75 + 2
                        anchors.rightMargin: VEGATheme.cardPadding * 0.75
                        anchors.topMargin: VEGATheme.cardHeaderPaddingV * 0.5
                        anchors.bottomMargin: VEGATheme.cardHeaderPaddingV * 0.5
                        spacing: VEGATheme.rowSpacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: ScreenTools.defaultFontPixelWidth * 0.6

                            QGCLabel {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: qsTr("[%1] %2").arg(cmdCard.modelData.resultLabel).arg(cmdCard.modelData.commandName)
                                color: cmdCard.modelData.isError ? VEGATheme.warning : VEGATheme.success
                                font.pointSize: ScreenTools.smallFontPointSize
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            QGCLabel {
                                text: cmdCard.modelData.timestamp
                                color: VEGATheme.muted
                                font.pointSize: ScreenTools.smallFontPointSize
                            }
                        }

                        QGCLabel {
                            Layout.fillWidth: true
                            text: cmdCard.modelData.detail
                            color: VEGATheme.textPrimary
                            font.pointSize: ScreenTools.smallFontPointSize
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }
        }
    }
}
