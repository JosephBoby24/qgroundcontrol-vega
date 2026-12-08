pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaRadio_root"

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
    readonly property var _rcUartEntry: root._controller ? root._controller.entryForName("RC_UART") : null
    readonly property var _rcBaudEntry: root._controller ? root._controller.entryForName("RC_BAUD") : null
    readonly property var _rcEnableEntry: root._controller ? root._controller.entryForName("RC_ENABLE") : null

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Radio")
        description: qsTr("RC input, channel monitor and UART2 allocation.")
        capabilityState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("RC receiver input is not implemented")
        message: qsTr("The firmware does not parse SBUS, CRSF or PPM and does not consume RC_CHANNELS_OVERRIDE or MANUAL_CONTROL. UART2 is configured as a secondary MAVLink telemetry endpoint.")
        accentColor: VEGATheme.warning
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width >= ScreenTools.defaultFontPixelWidth * 90 ? 2 : 1
        columnSpacing: ScreenTools.defaultFontPixelWidth
        rowSpacing: ScreenTools.defaultFontPixelHeight * 0.5

        VEGACard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Attitude Control")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported

            QGCLabel {
                Layout.fillWidth: true
                text: qsTr("Stick and mode controls are shown for reference only; no RC input path exists.")
                color: VEGATheme.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }

            Repeater {
                model: [ qsTr("Roll"), qsTr("Pitch"), qsTr("Yaw"), qsTr("Throttle") ]

                RowLayout {
                    required property string modelData
                    Layout.fillWidth: true
                    spacing: ScreenTools.defaultFontPixelWidth

                    QGCLabel {
                        Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 7
                        text: modelData
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize
                    }

                    QGCSlider {
                        Layout.fillWidth: true
                        from: 1000
                        to: 2000
                        value: 1500
                        enabled: false
                    }

                    QGCLabel {
                        Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 8
                        text: qsTr("Unavailable")
                        color: VEGATheme.muted
                        font.pointSize: ScreenTools.smallFontPointSize
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                QGCLabel {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 7
                    text: qsTr("Mode")
                    color: VEGATheme.textSecondary
                    font.pointSize: ScreenTools.defaultFontPointSize
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Selectable modes unsupported") ]
                    currentIndex: 0
                }
            }
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Channel Monitor")
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown

            VEGAKeyValueRow {
                label: qsTr("RC receiver")
                value: root._hasTelemetry && root.telemetry.rcTelemetryValid
                           ? qsTr("%1 channels").arg(root.telemetry.rcRawCount)
                           : qsTr("Unavailable")
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                QGCLabel {
                    Layout.fillWidth: true
                    text: qsTr("Active channels")
                    color: VEGATheme.textSecondary
                    font.pointSize: ScreenTools.defaultFontPointSize
                }

                QGCLabel {
                    objectName: "vegaRadio_channelCountValue"
                    text: {
                        if (root._hasTelemetry && root.telemetry.rcTelemetryValid) {
                            return String(root.telemetry.rcRawCount)
                        }
                        if (root._hasCaps) {
                            return String(root.capabilities.rcChannelCount)
                        }
                        return qsTr("Unavailable")
                    }
                    color: VEGATheme.textPrimary
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                QGCLabel {
                    Layout.fillWidth: true
                    text: qsTr("Receiver RSSI")
                    color: VEGATheme.textSecondary
                    font.pointSize: ScreenTools.defaultFontPointSize
                }

                QGCLabel {
                    objectName: "vegaRadio_rssiValue"
                    text: {
                        if (!root._hasTelemetry || !root.telemetry.rcTelemetryValid) {
                            return qsTr("Unavailable")
                        }
                        return root.telemetry.rcRssiAvailable
                                   ? qsTr("%1%").arg(root.telemetry.rcRssiRaw)
                                   : qsTr("Unavailable (255)")
                    }
                    color: (root._hasTelemetry && root.telemetry.rcTelemetryValid && root.telemetry.rcRssiAvailable)
                               ? VEGATheme.textPrimary
                               : VEGATheme.muted
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                    horizontalAlignment: Text.AlignRight
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelHeight * 0.2

                Repeater {
                    model: 8

                    RowLayout {
                        required property int index
                        Layout.fillWidth: true
                        spacing: ScreenTools.defaultFontPixelWidth * 0.6

                        QGCLabel {
                            Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 4
                            text: qsTr("CH%1").arg(index + 1)
                            color: VEGATheme.textSecondary
                            font.pointSize: ScreenTools.smallFontPointSize
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: Math.max(4, Math.round(ScreenTools.defaultFontPixelHeight * 0.3))
                            color: VEGATheme.bgPrimary
                            border.width: 1
                            border.color: VEGATheme.borderSubtle
                            radius: 0
                        }

                        QGCLabel {
                            Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 4
                            text: "--"
                            color: VEGATheme.muted
                            font.pointSize: ScreenTools.smallFontPointSize
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("UART2 Allocation (Read-Only)")
        subtitle: root._hasCaps
                      ? root.capabilities.rcTelemetryPortDetail
                      : qsTr("RC_UART, RC_BAUD and RC_ENABLE describe the secondary MAVLink port")

        GridLayout {
            Layout.fillWidth: true
            columns: root.width >= ScreenTools.defaultFontPixelWidth * 70 ? 3 : 1
            columnSpacing: ScreenTools.defaultFontPixelWidth * 2
            rowSpacing: ScreenTools.defaultFontPixelHeight * 0.25

            VEGAKeyValueRow {
                label: qsTr("RC_UART")
                value: (root._rcUartEntry && root._rcUartEntry.presentOnVehicle)
                           ? root._rcUartEntry.confirmedDisplayValue
                           : qsTr("Unavailable")
                detail: root._rcUartEntry ? root._rcUartEntry.shortDescription : ""
            }

            VEGAKeyValueRow {
                objectName: "vegaRadio_uart2PortValue"
                label: qsTr("UART2 port")
                value: (root._rcUartEntry && root._rcUartEntry.presentOnVehicle)
                           ? root._rcUartEntry.confirmedDisplayValue
                           : qsTr("Unavailable")
            }

            VEGAKeyValueRow {
                label: qsTr("RC_BAUD")
                value: (root._rcBaudEntry && root._rcBaudEntry.presentOnVehicle)
                           ? root._rcBaudEntry.confirmedDisplayValue
                           : qsTr("Unavailable")
                detail: root._rcBaudEntry ? root._rcBaudEntry.shortDescription : ""
            }

            VEGAKeyValueRow {
                objectName: "vegaRadio_uart2BaudValue"
                label: qsTr("UART2 baud")
                value: (root._rcBaudEntry && root._rcBaudEntry.presentOnVehicle)
                           ? root._rcBaudEntry.confirmedDisplayValue
                           : qsTr("Unavailable")
            }

            VEGAKeyValueRow {
                label: qsTr("RC_ENABLE")
                value: (root._rcEnableEntry && root._rcEnableEntry.presentOnVehicle)
                           ? root._rcEnableEntry.confirmedDisplayValue
                           : qsTr("Unavailable")
                detail: root._rcEnableEntry ? root._rcEnableEntry.shortDescription : ""
            }

            VEGAKeyValueRow {
                objectName: "vegaRadio_uart2EnableValue"
                label: qsTr("Secondary MAVLink flag")
                value: (root._rcEnableEntry && root._rcEnableEntry.presentOnVehicle)
                           ? root._rcEnableEntry.confirmedDisplayValue
                           : qsTr("Unavailable")
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("RC Calibration")
        showBadge: true
        badgeState: VEGACapabilityModel.Unsupported

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton {
                objectName: "vegaRadio_btnCalibrate"
                text: qsTr("Calibrate Radio")
                enabled: false
            }

            QGCButton {
                text: qsTr("Bind Receiver")
                enabled: false
            }

            QGCButton {
                text: qsTr("Set Channel Mapping")
                enabled: false
            }

            Item { Layout.fillWidth: true }
        }

        QGCLabel {
            Layout.fillWidth: true
            text: qsTr("Calibration and channel mapping are unavailable until the firmware implements an RC input path.")
            color: VEGATheme.muted
            font.pointSize: ScreenTools.smallFontPointSize
            wrapMode: Text.WordWrap
        }
    }
}
