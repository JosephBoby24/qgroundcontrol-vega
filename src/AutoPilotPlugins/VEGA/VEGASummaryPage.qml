import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaSummary_root"

    property var activeVehicle: null
    property var capabilities: null
    property var telemetry: null
    property var parameterController: null

    readonly property bool _hasCaps: root.capabilities !== null
    readonly property bool _hasTelemetry: root.telemetry !== null
    readonly property var _controller: root.parameterController
                                         ? root.parameterController
                                         : (root.activeVehicle && root.activeVehicle.autopilotPlugin
                                                ? root.activeVehicle.autopilotPlugin.parameterController
                                                : null)

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Vehicle Setup Summary")
        description: qsTr("Firmware identity, live telemetry and confirmed subsystem capabilities.")
        capabilityState: root._hasCaps ? root.capabilities.connectionState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("RAM-only configuration")
        message: qsTr("Parameter changes take effect immediately but reset when the vehicle reboots. Arming, mode switching, motor output and flash persistence are not available in the current firmware.")
        accentColor: VEGATheme.warning
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width >= ScreenTools.defaultFontPixelWidth * 95 ? 2 : 1
        columnSpacing: ScreenTools.defaultFontPixelWidth
        rowSpacing: ScreenTools.defaultFontPixelHeight * 0.5

        VEGACard {
            objectName: "vegaSummary_identityCard"
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Vehicle")
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.firmwareIdentityState : VEGACapabilityModel.Unknown
            badgeLabel: root._hasCaps ? root.capabilities.firmwareIdentityString : ""

            VEGAKeyValueRow {
                label: qsTr("Platform")
                value: qsTr("VEGA ARIES")
            }

            VEGAKeyValueRow {
                label: qsTr("Vehicle / Autopilot")
                value: root._hasCaps
                           ? qsTr("%1 · %2").arg(root.capabilities.vehicleTypeLabel).arg(root.capabilities.autopilotTypeLabel)
                           : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Firmware")
                value: root._hasCaps
                           ? qsTr("%1 · v%2").arg(root.capabilities.firmwareIdentityString).arg(root.capabilities.firmwareVersionString)
                           : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("MAVLink capabilities")
                value: root._hasCaps ? root.capabilities.mavlinkCapabilitiesSummary : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Connection")
                value: root._hasCaps ? root.capabilities.connectionDetail : ""
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.connectionState : VEGACapabilityModel.Unknown
            }

            VEGAKeyValueRow {
                label: qsTr("Configured frame (RAM)")
                value: {
                    if (!root._hasCaps || root.capabilities.frameParamState !== VEGACapabilityModel.Available) {
                        return qsTr("Unknown")
                    }
                    if (root.capabilities.frameTypeValue === 0) {
                        return qsTr("Quad Plus (0)")
                    }
                    if (root.capabilities.frameTypeValue === 1) {
                        return qsTr("Quad X (1)")
                    }
                    return qsTr("%1 / %2").arg(root.capabilities.frameClassLabel).arg(root.capabilities.frameTypeLabel)
                }
            }

            VEGAKeyValueRow {
                label: qsTr("Parameter storage (RAM-only)")
                value: root._controller
                           ? qsTr("%1/%2 loaded (%3)")
                                 .arg(root._controller.loadedCount)
                                 .arg(root._controller.expectedCount)
                                 .arg(root._controller.readStateLabel)
                           : qsTr("Unavailable")
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.parametersState : VEGACapabilityModel.Unknown
            }
        }

        VEGACard {
            objectName: "vegaSummary_telemetryCard"
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Live Telemetry")
            showBadge: true
            badgeState: (root._hasTelemetry && root.telemetry.linkActive)
                            ? VEGACapabilityModel.Available
                            : VEGACapabilityModel.NotDetected
            badgeLabel: (root._hasTelemetry && root.telemetry.linkActive) ? qsTr("Live") : qsTr("No link")

            VEGAKeyValueRow {
                label: qsTr("System health")
                value: root._hasCaps ? root.capabilities.sysHealthDetail : qsTr("Awaiting HEARTBEAT")
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.sysHealthState : VEGACapabilityModel.Unknown
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    QGCLabel {
                        text: qsTr("Attitude (roll / pitch / yaw)")
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize
                    }

                    QGCLabel {
                        text: qsTr("ATTITUDE / VehicleFactGroup")
                        color: VEGATheme.muted
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }

                QGCLabel {
                    objectName: "vegaSummary_attitudeValue"
                    text: (root._hasTelemetry && root.telemetry.attitudeValid)
                              ? qsTr("%1° / %2° / %3°")
                                    .arg(root.telemetry.rollDeg.toFixed(1))
                                    .arg(root.telemetry.pitchDeg.toFixed(1))
                                    .arg(root.telemetry.yawDeg.toFixed(1))
                              : qsTr("Unavailable")
                    color: (root._hasTelemetry && root.telemetry.attitudeValid)
                               ? VEGATheme.textPrimary
                               : VEGATheme.muted
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    QGCLabel {
                        text: qsTr("Barometric altitude")
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize
                    }

                    QGCLabel {
                        text: qsTr("HIGHRES_IMU / GLOBAL_POSITION_INT")
                        color: VEGATheme.muted
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }

                QGCLabel {
                    objectName: "vegaSummary_baroAltValue"
                    text: {
                        if (!root._hasTelemetry || !root.telemetry.baroTelemetryValid) {
                            return qsTr("Unavailable")
                        }
                        if (root.telemetry.relativeAltValid) {
                            return qsTr("%1 m AGL · %2 hPa")
                                       .arg(root.telemetry.relativeAltM.toFixed(2))
                                       .arg(root.telemetry.absPressureHpa.toFixed(1))
                        }
                        return qsTr("%1 m · %2 hPa")
                                   .arg(root.telemetry.pressureAltM.toFixed(2))
                                   .arg(root.telemetry.absPressureHpa.toFixed(1))
                    }
                    color: (root._hasTelemetry && root.telemetry.baroTelemetryValid)
                               ? VEGATheme.textPrimary
                               : VEGATheme.muted
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    QGCLabel {
                        text: qsTr("CPU load / loop rate")
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize
                    }

                    QGCLabel {
                        text: qsTr("SYS_STATUS / CPU_PCT / LOOP_HZ")
                        color: VEGATheme.muted
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }

                QGCLabel {
                    objectName: "vegaSummary_cpuLoadValue"
                    text: {
                        if (!root._hasTelemetry) {
                            return qsTr("Unavailable")
                        }
                        const hasCpu = root.telemetry.cpuPctValid || root.telemetry.sysStatusValid
                        const hasLoop = root.telemetry.loopHzValid
                        if (!hasCpu && !hasLoop) {
                            return qsTr("Unavailable")
                        }
                        const cpuText = root.telemetry.cpuPctValid
                                            ? qsTr("%1%").arg(root.telemetry.cpuPct.toFixed(1))
                                            : (root.telemetry.sysStatusValid
                                                   ? qsTr("%1%").arg(root.telemetry.cpuLoadPct.toFixed(1))
                                                   : qsTr("--"))
                        return hasLoop
                                   ? qsTr("%1 · %2 Hz").arg(cpuText).arg(root.telemetry.loopHz.toFixed(0))
                                   : cpuText
                    }
                    color: (root._hasTelemetry && (root.telemetry.cpuPctValid || root.telemetry.sysStatusValid || root.telemetry.loopHzValid))
                               ? VEGATheme.textPrimary
                               : VEGATheme.muted
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    QGCLabel {
                        text: qsTr("Battery voltage")
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize
                    }

                    QGCLabel {
                        text: qsTr("SYS_STATUS ADC · current / SoC unsupported")
                        color: VEGATheme.muted
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }

                QGCLabel {
                    objectName: "vegaSummary_batteryValue"
                    text: {
                        if (root._hasTelemetry && root.telemetry.batteryVoltageValid) {
                            return qsTr("%1 V").arg(root.telemetry.batteryVoltageV.toFixed(2))
                        }
                        if (root._hasCaps && root.capabilities.batteryVoltageKnown) {
                            return qsTr("%1 V").arg(root.capabilities.batteryVoltageV.toFixed(2))
                        }
                        return qsTr("Unavailable")
                    }
                    color: ((root._hasTelemetry && root.telemetry.batteryVoltageValid) ||
                            (root._hasCaps && root.capabilities.batteryVoltageKnown))
                               ? VEGATheme.textPrimary
                               : VEGATheme.muted
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                }
            }

            VEGAKeyValueRow {
                objectName: "vegaSummary_systemStatusBadge"
                label: qsTr("Reported mode / arm state")
                value: root._hasCaps && root.capabilities.currentFlightModeLabel !== ""
                           ? qsTr("%1 · Disarmed").arg(root.capabilities.currentFlightModeLabel)
                           : qsTr("PreFlight · Disarmed")
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unsupported
            }
        }

        VEGACard {
            objectName: "vegaSummary_hardwareCard"
            Layout.fillWidth: true
            Layout.columnSpan: root.width >= ScreenTools.defaultFontPixelWidth * 95 ? 2 : 1
            title: qsTr("Hardware and Subsystems")
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.connectionState : VEGACapabilityModel.Unknown

            GridLayout {
                Layout.fillWidth: true
                columns: root.width >= ScreenTools.defaultFontPixelWidth * 70 ? 2 : 1
                columnSpacing: ScreenTools.defaultFontPixelWidth * 2
                rowSpacing: ScreenTools.defaultFontPixelHeight * 0.25

                VEGAKeyValueRow {
                    label: qsTr("IMU")
                    detail: root._hasCaps ? root.capabilities.imuDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.imuState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("Barometer")
                    detail: root._hasCaps ? root.capabilities.baroDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.baroState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("GNSS")
                    value: {
                        if (root._hasTelemetry && root.telemetry.gnssTelemetryValid) {
                            return root.telemetry.gnssSatellites >= 0
                                       ? qsTr("%1 (%2 sats)").arg(root.telemetry.gnssFixLabel).arg(root.telemetry.gnssSatellites)
                                       : root.telemetry.gnssFixLabel
                        }
                        if (root._hasCaps && (root.capabilities.gnssState === VEGACapabilityModel.Available ||
                                              root.capabilities.gnssState === VEGACapabilityModel.Connected)) {
                            return root.capabilities.gnssSatelliteCount >= 0
                                       ? qsTr("%1 (%2 sats)").arg(root.capabilities.gnssFixLabel).arg(root.capabilities.gnssSatelliteCount)
                                       : root.capabilities.gnssFixLabel
                        }
                        return ""
                    }
                    detail: root._hasCaps ? root.capabilities.gnssDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.gnssState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("Magnetometer")
                    detail: root._hasCaps ? root.capabilities.magDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.magState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("Battery telemetry")
                    detail: root._hasCaps ? root.capabilities.batteryDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("RC input")
                    detail: root._hasCaps ? root.capabilities.rcDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("Motor output")
                    detail: root._hasCaps ? root.capabilities.motorOutputDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.motorOutputState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("Arming")
                    detail: root._hasCaps ? root.capabilities.armingDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.armingState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("Mission")
                    detail: root._hasCaps ? root.capabilities.missionDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.missionState : VEGACapabilityModel.Unknown
                }

                VEGAKeyValueRow {
                    label: qsTr("PID / rate tuning")
                    detail: root._hasCaps ? root.capabilities.tuningDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown
                }
            }
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.columnSpan: root.width >= ScreenTools.defaultFontPixelWidth * 95 ? 2 : 1
            title: qsTr("Unsupported actions")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                QGCButton {
                    text: qsTr("Arm Vehicle")
                    enabled: false
                }

                QGCButton {
                    text: qsTr("Switch Flight Mode")
                    enabled: false
                }

                QGCButton {
                    text: qsTr("Save Parameters to Flash")
                    enabled: false
                }

                Item { Layout.fillWidth: true }
            }

            QGCLabel {
                Layout.fillWidth: true
                text: qsTr("These actions remain disabled because the firmware does not advertise safe arming, mode switching or persistent parameter storage.")
                color: VEGATheme.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }
        }
    }
}
