import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root

    property var activeVehicle: null
    property var capabilities: null

    readonly property bool _hasCaps: capabilities !== null

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("VEGA ARIES Summary")
        description: qsTr("Verified identity, parameter-level frame metadata, and live subsystem capabilities reported over MAVLink.")
        capabilityState: root._hasCaps ? root.capabilities.connectionState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Phase 1 Foundation — Truthful Hardware Reporting")
        message: qsTr("All states below are derived from live MAVLink messages and confirmed parameters. Unimplemented subsystems are explicitly shown as Unsupported or Unknown.")
        accentColor: VEGATheme.accentCyan
        backgroundColor: VEGATheme.accentSubtle
    }

    GridLayout {
        Layout.fillWidth: true
        columns: root.width >= ScreenTools.defaultFontPixelWidth * 85 ? 2 : 1
        columnSpacing: ScreenTools.defaultFontPixelWidth * 1.5
        rowSpacing: ScreenTools.defaultFontPixelHeight * 0.9

        VEGACard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Vehicle Identity")
            subtitle: qsTr("MAVLink HEARTBEAT and AUTOPILOT_VERSION")
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.firmwareIdentityState : VEGACapabilityModel.Unknown

            VEGAKeyValueRow {
                label: qsTr("Platform")
                value: qsTr("VEGA ARIES")
                valueColor: VEGATheme.accentCyan
            }

            VEGAKeyValueRow {
                label: qsTr("Vehicle Type")
                value: root._hasCaps ? root.capabilities.vehicleTypeLabel : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Autopilot Type")
                value: root._hasCaps ? root.capabilities.autopilotTypeLabel : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Firmware Version")
                value: root._hasCaps ? root.capabilities.firmwareVersionString : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Firmware Identity")
                value: root._hasCaps ? root.capabilities.firmwareIdentityString : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Connection Status")
                detail: root._hasCaps ? root.capabilities.connectionDetail : ""
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.connectionState : VEGACapabilityModel.Unknown
            }
        }

        VEGACard {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            title: qsTr("Frame Configuration")
            subtitle: qsTr("Parameter-level metadata (not verified flight capability)")
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.frameParamState : VEGACapabilityModel.Unknown

            VEGAKeyValueRow {
                label: qsTr("Frame Class (FRAME_CLASS)")
                value: root._hasCaps ? root.capabilities.frameClassLabel : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Frame Type (FRAME_TYPE)")
                value: root._hasCaps ? root.capabilities.frameTypeLabel : qsTr("Unknown")
            }

            VEGAKeyValueRow {
                label: qsTr("Configured Geometry")
                value: {
                    if (!root._hasCaps || root.capabilities.frameParamState !== VEGACapabilityModel.Available) {
                        return qsTr("Unknown")
                    }
                    if (root.capabilities.frameTypeValue === 0) {
                        return qsTr("Quadrotor — Plus (+)")
                    }
                    if (root.capabilities.frameTypeValue === 1) {
                        return qsTr("Quadrotor — X")
                    }
                    return qsTr("Unknown")
                }
            }

            VEGAKeyValueRow {
                label: qsTr("Operational Flight Capability")
                detail: root._hasCaps ? root.capabilities.frameDetail : ""
                showBadge: true
                badgeState: root._hasCaps ? root.capabilities.frameOperationalState : VEGACapabilityModel.Unknown
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Hardware & System Status")
        subtitle: qsTr("Live capability states across sensors, power, control, and autonomy subsystems")

        VEGAKeyValueRow {
            label: qsTr("IMU (Gyro / Accelerometer)")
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
            label: qsTr("GNSS Receiver")
            detail: root._hasCaps ? root.capabilities.gnssDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.gnssState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Battery Telemetry")
            value: (root._hasCaps && root.capabilities.batteryVoltageKnown)
                       ? qsTr("%1 V").arg(root.capabilities.batteryVoltageV.toFixed(2))
                       : ""
            detail: root._hasCaps ? root.capabilities.batteryDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("RC Input")
            detail: root._hasCaps ? root.capabilities.rcDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Motor Output Capability")
            detail: root._hasCaps ? root.capabilities.motorOutputDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.motorOutputState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Arming Capability")
            detail: root._hasCaps ? root.capabilities.armingDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.armingState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Mission Capability")
            detail: root._hasCaps ? root.capabilities.missionDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.missionState : VEGACapabilityModel.Unknown
        }
    }
}
