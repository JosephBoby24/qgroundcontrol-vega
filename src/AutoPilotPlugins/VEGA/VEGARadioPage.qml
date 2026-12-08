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
        title: qsTr("Radio (RC Input)")
        description: qsTr("Reports RC receiver input capability and active channel telemetry.")
        capabilityState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("RC Receiver Input Unsupported in Current Firmware")
        message: qsTr("Current VEGA ARIES firmware does not integrate an RC receiver input path (SBUS/CRSF). MAVLink RC_CHANNELS explicitly reports 0 channels and unknown RSSI.")
        accentColor: VEGATheme.muted
        backgroundColor: VEGATheme.mutedSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("RC Subsystem State")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("RC Input Support")
            detail: root._hasCaps ? root.capabilities.rcDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.rcState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Active RC Channels")
            value: root._hasCaps ? String(root.capabilities.rcChannelCount) : qsTr("0")
        }

        VEGAKeyValueRow {
            label: qsTr("Calibration Workflow")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported
        }
    }
}
