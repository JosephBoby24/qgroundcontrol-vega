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
        title: qsTr("Sensors")
        description: qsTr("Live sensor presence, health, and detection state reported via MAVLink SYS_STATUS and GPS_RAW_INT.")
        capabilityState: root._hasCaps ? root.capabilities.imuState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Diagnostic Sensor Readout Only")
        message: qsTr("A sensor marked 'Not detected' indicates no hardware or valid NMEA/sensor stream is reported by SYS_STATUS, not a communication failure. Calibration workflows belong to a future phase once firmware calibration operations are supported.")
        accentColor: VEGATheme.accentCyan
        backgroundColor: VEGATheme.accentSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Onboard & External Sensors")

        VEGAKeyValueRow {
            label: qsTr("IMU (3D Gyro & Accelerometer)")
            detail: root._hasCaps ? root.capabilities.imuDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.imuState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Barometer (Absolute Pressure)")
            detail: root._hasCaps ? root.capabilities.baroDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.baroState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("GNSS Receiver")
            value: {
                if (!root._hasCaps) {
                    return ""
                }
                if (root.capabilities.gnssState === VEGACapabilityModel.Available
                        || root.capabilities.gnssState === VEGACapabilityModel.Connected) {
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
            label: qsTr("Magnetometer (Compass)")
            detail: root._hasCaps ? root.capabilities.magDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.magState : VEGACapabilityModel.Unknown
        }
    }
}
