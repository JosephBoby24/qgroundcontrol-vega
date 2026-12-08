import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaFlightModes_root"

    property var activeVehicle: null
    property var capabilities: null
    property var telemetry: null

    readonly property bool _hasCaps: capabilities !== null
    readonly property bool _hasTelemetry: telemetry !== null

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Flight Modes")
        description: qsTr("Reported mode state and mode-switching capability.")
        capabilityState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Selectable flight modes are not supported")
        message: qsTr("The firmware reports base_mode=0 (PreFlight) while disarmed and rejects MAV_CMD_DO_SET_MODE. The controls below are shown for reference only and cannot be changed.")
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
            title: qsTr("Mode Configuration")
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                QGCLabel {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 10
                    text: qsTr("Mode channel")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unassigned") ]
                    currentIndex: 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelWidth

                QGCLabel {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 10
                    text: qsTr("Mode switch")
                    color: VEGATheme.textSecondary
                }

                QGCComboBox {
                    Layout.fillWidth: true
                    enabled: false
                    model: [ qsTr("Unavailable") ]
                    currentIndex: 0
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: VEGATheme.borderSubtle
            }

            Repeater {
                model: 6

                RowLayout {
                    required property int index
                    Layout.fillWidth: true
                    spacing: ScreenTools.defaultFontPixelWidth

                    QGCLabel {
                        Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 10
                        text: qsTr("Flight Mode %1").arg(index + 1)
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
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Switch Options")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Enable mode switch")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Enable mode buttons")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Enable flaps")
                enabled: false
            }

            QGCCheckBox {
                Layout.fillWidth: true
                text: qsTr("Enable returns to launch")
                enabled: false
            }

            QGCLabel {
                Layout.fillWidth: true
                text: qsTr("No mode switch, button or switch assignment is read by the current firmware.")
                color: VEGATheme.muted
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Reported Mode")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            objectName: "vegaFlightModes_modeValue"
            label: qsTr("Current reported mode and arm state")
            value: {
                if (root._hasTelemetry && root.telemetry.linkActive) {
                    return qsTr("%1 · %2").arg(root.telemetry.flightModeLabel).arg(root.telemetry.armed ? qsTr("Armed") : qsTr("Disarmed"))
                }
                if (root._hasCaps && root.capabilities.currentFlightModeLabel !== "") {
                    return root.capabilities.currentFlightModeLabel
                }
                return qsTr("Unknown")
            }
            detail: root._hasTelemetry
                        ? qsTr("HEARTBEAT base_mode=%1 · custom_mode=%2").arg(root.telemetry.baseMode).arg(root.telemetry.customMode)
                        : ""
        }

        VEGAKeyValueRow {
            label: qsTr("Mode switching")
            detail: root._hasCaps ? root.capabilities.flightModesDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton {
                objectName: "vegaFlightModes_btnUnsupportedSelect"
                text: qsTr("Select Mode")
                enabled: false
            }

            QGCLabel {
                Layout.fillWidth: true
                text: qsTr("MAV_CMD_DO_SET_MODE and SET_MODE are rejected by the firmware.")
                color: VEGATheme.muted
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
            }
        }
    }
}
