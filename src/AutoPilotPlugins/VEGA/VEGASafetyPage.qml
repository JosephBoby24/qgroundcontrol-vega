pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaSafety_root"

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
    readonly property var _healthPollEntry: root._controller ? root._controller.entryForName("HEALTH_POLL_MS") : null
    readonly property bool _twoColSafety: root.width >= VEGATheme.twoColBreakpoint

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Safety")
        description: qsTr("Failsafe, geofence, return-to-launch and arming policy, plus live system health.")
        capabilityState: root._hasCaps ? root.capabilities.sysHealthState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        tagLabel: qsTr("Safety Gate")
        title: qsTr("Arming, failsafes and RTL are not implemented")
        message: qsTr("MAV_CMD_COMPONENT_ARM_DISARM is denied and NAV_RETURN_TO_LAUNCH is rejected. No actuator path, pre-arm state machine, failsafe action, geofence or safety parameters exist in the current firmware.")
        accentColor: VEGATheme.warning
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root._twoColSafety ? 2 : 1
        columnSpacing: VEGATheme.gridGap
        rowSpacing: VEGATheme.sectionSpacing

        VEGACard {
            Layout.fillWidth: true
            Layout.fillHeight: root._twoColSafety
            Layout.alignment: Qt.AlignTop
            title: qsTr("General Failsafe")
            subtitle: qsTr("No firmware failsafe triggers implemented")
            showBadge: true
            badgeObjectName: "vegaSafety_failsafeBadge"
            badgeState: VEGACapabilityModel.Unsupported

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.preferredWidth: VEGATheme.formLabelWidth * 0.9
                    text: qsTr("RC loss")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unsupported") ]
                    currentIndex: 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.preferredWidth: VEGATheme.formLabelWidth * 0.9
                    text: qsTr("Battery low")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unsupported") ]
                    currentIndex: 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.preferredWidth: VEGATheme.formLabelWidth * 0.9
                    text: qsTr("Data link loss")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unsupported") ]
                    currentIndex: 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.preferredWidth: VEGATheme.formLabelWidth * 0.9
                    text: qsTr("GCS loss")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unsupported") ]
                    currentIndex: 0
                }
            }
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.fillHeight: root._twoColSafety
            Layout.alignment: Qt.AlignTop
            title: qsTr("Geofence")
            subtitle: qsTr("No navigation boundary path in firmware")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Enable geofence")
                enabled: false
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.preferredWidth: VEGATheme.formLabelWidth * 0.9
                    text: qsTr("Fence action")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unsupported") ]
                    currentIndex: 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.fillWidth: true
                    text: qsTr("Maximum altitude")
                    color: VEGATheme.textSecondary
                }

                QGCTextField {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 12
                    text: qsTr("--")
                    enabled: false
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.fillWidth: true
                    text: qsTr("Maximum radius")
                    color: VEGATheme.textSecondary
                }

                QGCTextField {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 12
                    text: qsTr("--")
                    enabled: false
                }
            }
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.fillHeight: root._twoColSafety
            Layout.alignment: Qt.AlignTop
            title: qsTr("Return to Launch")
            subtitle: qsTr("NAV_RETURN_TO_LAUNCH rejected by firmware")
            showBadge: true
            badgeObjectName: "vegaSafety_rtlBadge"
            badgeState: VEGACapabilityModel.Unsupported

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.fillWidth: true
                    text: qsTr("Return altitude")
                    color: VEGATheme.textSecondary
                }

                QGCTextField {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 12
                    text: qsTr("--")
                    enabled: false
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.fillWidth: true
                    text: qsTr("Loiter time")
                    color: VEGATheme.textSecondary
                }

                QGCTextField {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 12
                    text: qsTr("--")
                    enabled: false
                }
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Land after return to launch")
                enabled: false
            }
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.fillHeight: root._twoColSafety
            Layout.alignment: Qt.AlignTop
            title: qsTr("Arming Checks")
            subtitle: qsTr("Arming state machine unsupported in current firmware")
            showBadge: true
            badgeObjectName: "vegaSafety_armingBadge"
            badgeState: root._hasCaps ? root.capabilities.armingState : VEGACapabilityModel.Unsupported

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Safety switch")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("GPS lock")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("EKF / attitude")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Magnetometer")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Battery level")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("RC input")
                enabled: false
            }

            QGCLabel {
                Layout.fillWidth: true
                text: root._hasCaps ? root.capabilities.armingDetail : qsTr("Arming is unavailable.")
                color: VEGATheme.muted
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Live System Health")
        subtitle: qsTr("HEARTBEAT system_status, SYS_HLTH, CPU/RAM metrics, and task timings")
        showBadge: true
        badgeObjectName: "vegaSafety_sysHealthBadge"
        badgeState: root._hasCaps ? root.capabilities.sysHealthState : VEGACapabilityModel.Unknown
        badgeLabel: (root._hasTelemetry && root.telemetry.sysHealthValid)
                        ? root.telemetry.sysHealthLabel
                        : ""

        VEGAKeyValueRow {
            label: qsTr("Overall firmware health")
            value: root._hasCaps ? root.capabilities.sysHealthDetail : qsTr("Awaiting HEARTBEAT")
            showDivider: true
        }

        GridLayout {
            Layout.fillWidth: true
            columns: root.width >= VEGATheme.subgridBreakpoint ? 2 : 1
            columnSpacing: VEGATheme.gridGap
            rowSpacing: VEGATheme.cardBodySpacing

            VEGAKeyValueRow {
                label: qsTr("HEARTBEAT system_status")
                valueObjectName: "vegaSafety_systemStatusValue"
                value: (root._hasTelemetry && root.telemetry.sysStatusValid)
                           ? root.telemetry.systemStatusLabel
                           : qsTr("Unavailable")
                valueColor: (root._hasTelemetry && root.telemetry.sysStatusValid)
                                ? VEGATheme.textPrimary
                                : VEGATheme.muted
                labelColumnWidth: Math.round(ScreenTools.defaultFontPixelWidth * 18)
                showDivider: true
            }

            VEGAKeyValueRow {
                label: qsTr("CPU utilization")
                valueObjectName: "vegaSafety_cpuPctValue"
                value: {
                    if (!root._hasTelemetry) {
                        return qsTr("Unavailable")
                    }
                    if (root.telemetry.cpuPctValid) {
                        return root.telemetry.cpuPeakPctValid
                                   ? qsTr("%1% (peak %2%)")
                                         .arg(root.telemetry.cpuPct.toFixed(1))
                                         .arg(root.telemetry.cpuPeakPct.toFixed(1))
                                   : qsTr("%1%").arg(root.telemetry.cpuPct.toFixed(1))
                    }
                    if (root.telemetry.sysStatusValid) {
                        return qsTr("%1%").arg(root.telemetry.cpuLoadPct.toFixed(1))
                    }
                    return qsTr("Unavailable")
                }
                valueColor: (root._hasTelemetry && (root.telemetry.cpuPctValid || root.telemetry.sysStatusValid))
                                ? VEGATheme.textPrimary
                                : VEGATheme.muted
                labelColumnWidth: Math.round(ScreenTools.defaultFontPixelWidth * 18)
                showDivider: true
            }

            VEGAKeyValueRow {
                label: qsTr("RAM / stack peak")
                valueObjectName: "vegaSafety_ramPctValue"
                value: {
                    if (!root._hasTelemetry || !root.telemetry.ramPctValid) {
                        return qsTr("Unavailable")
                    }
                    return root.telemetry.stackPeakValid
                               ? qsTr("%1% · %2 B")
                                     .arg(root.telemetry.ramPct.toFixed(1))
                                     .arg(root.telemetry.stackPeakBytes.toFixed(0))
                               : qsTr("%1%").arg(root.telemetry.ramPct.toFixed(1))
                }
                valueColor: (root._hasTelemetry && root.telemetry.ramPctValid)
                                ? VEGATheme.textPrimary
                                : VEGATheme.muted
                labelColumnWidth: Math.round(ScreenTools.defaultFontPixelWidth * 18)
                showDivider: true
            }

            VEGAKeyValueRow {
                label: qsTr("Control loop / task maximum")
                valueObjectName: "vegaSafety_loopHzValue"
                value: {
                    if (!root._hasTelemetry || !root.telemetry.loopHzValid) {
                        return qsTr("Unavailable")
                    }
                    return root.telemetry.taskMaxValid
                               ? qsTr("%1 Hz · %2 µs")
                                     .arg(root.telemetry.loopHz.toFixed(0))
                                     .arg(root.telemetry.taskMaxUs.toFixed(0))
                               : qsTr("%1 Hz").arg(root.telemetry.loopHz.toFixed(0))
                }
                valueColor: (root._hasTelemetry && root.telemetry.loopHzValid)
                                ? VEGATheme.textPrimary
                                : VEGATheme.muted
                labelColumnWidth: Math.round(ScreenTools.defaultFontPixelWidth * 18)
                showDivider: true
            }
        }

        VEGAKeyValueRow {
            label: qsTr("Board temperature")
            value: (root._hasTelemetry && root.telemetry.boardTempValid)
                       ? qsTr("%1 °C").arg(root.telemetry.boardTempC.toFixed(1))
                       : qsTr("Unavailable")
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Task execution times (IMU / baro / MAVLink RX / TX)")
            value: {
                if (!root._hasTelemetry) {
                    return qsTr("Unavailable")
                }
                const hasAny = root.telemetry.taskImuValid || root.telemetry.taskBaroValid ||
                               root.telemetry.taskMavRxValid || root.telemetry.taskMavTxValid
                if (!hasAny) {
                    return qsTr("Unavailable")
                }
                const fmt = function(valid, val) { return valid ? val.toFixed(0) + "µs" : "--" }
                return qsTr("%1 / %2 / %3 / %4")
                           .arg(fmt(root.telemetry.taskImuValid, root.telemetry.taskImuUs))
                           .arg(fmt(root.telemetry.taskBaroValid, root.telemetry.taskBaroUs))
                           .arg(fmt(root.telemetry.taskMavRxValid, root.telemetry.taskMavRxUs))
                           .arg(fmt(root.telemetry.taskMavTxValid, root.telemetry.taskMavTxUs))
            }
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("MAVLink comm drops / errors")
            value: (root._hasTelemetry && root.telemetry.sysStatusValid)
                       ? qsTr("%1% drop · %2 errors")
                             .arg(root.telemetry.commDropRatePct.toFixed(2))
                             .arg(root.telemetry.commErrors)
                       : qsTr("Unavailable")
            detail: (root._healthPollEntry && root._healthPollEntry.presentOnVehicle)
                        ? qsTr("HEALTH_POLL_MS = %1 (read-only)").arg(root._healthPollEntry.confirmedDisplayValue)
                        : qsTr("HEALTH_POLL_MS unavailable")
            showDivider: false
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Diagnostic Log")
        subtitle: qsTr("Recent STATUSTEXT health events (maximum 12)")

        RowLayout {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCLabel {
                Layout.fillWidth: true
                text: root._hasTelemetry
                          ? qsTr("%1 event(s) captured").arg(root.telemetry.healthLogCount)
                          : qsTr("No telemetry model")
                color: VEGATheme.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize
            }

            QGCButton {
                objectName: "vegaSafety_clearLogBtn"
                text: qsTr("Clear")
                enabled: root._hasTelemetry && root.telemetry.healthLogCount > 0
                onClicked: {
                    if (root.telemetry) {
                        root.telemetry.clearHealthLog()
                    }
                }
            }
        }

        ColumnLayout {
            objectName: "vegaSafety_diagLogList"
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelHeight * 0.25

            QGCLabel {
                Layout.fillWidth: true
                visible: !root._hasTelemetry || root.telemetry.healthLogCount === 0
                text: qsTr("No STATUSTEXT events recorded in this session.")
                color: VEGATheme.muted
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: root._hasTelemetry ? root.telemetry.healthLog : []

                ColumnLayout {
                    id: logEntry
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: ScreenTools.defaultFontPixelHeight * 0.12

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 1
                        color: VEGATheme.borderDivider
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: ScreenTools.defaultFontPixelWidth * 0.6

                        QGCLabel {
                            text: logEntry.modelData.severityLabel
                            color: {
                                if (logEntry.modelData.isCritical) {
                                    return VEGATheme.error
                                }
                                if (logEntry.modelData.isWarning) {
                                    return VEGATheme.warning
                                }
                                return VEGATheme.textSecondary
                            }
                            font.pointSize: ScreenTools.smallFontPointSize
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        QGCLabel {
                            text: logEntry.modelData.timestamp
                            color: VEGATheme.muted
                            font.pointSize: ScreenTools.smallFontPointSize
                        }
                    }

                    QGCLabel {
                        Layout.fillWidth: true
                        text: logEntry.modelData.text
                        color: VEGATheme.textPrimary
                        font.pointSize: ScreenTools.smallFontPointSize
                        wrapMode: Text.WordWrap
                    }
                }
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Safety Actions")
        subtitle: qsTr("Arming, failsafe, geofence, and RTL commands remain disabled cleanly")
        showBadge: true
        badgeState: VEGACapabilityModel.Unsupported

        Flow {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCButton {
                objectName: "vegaSafety_btnTestArm"
                text: qsTr("Arm / Disarm Test")
                enabled: false
            }

            QGCButton {
                text: qsTr("Configure RC Failsafe")
                enabled: false
            }

            QGCButton {
                text: qsTr("Configure Battery Failsafe")
                enabled: false
            }

            QGCButton {
                text: qsTr("Enable Geofence")
                enabled: false
            }

            QGCButton {
                text: qsTr("Trigger Return to Launch")
                enabled: false
            }
        }
    }
}
