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
        title: qsTr("Flight Modes")
        description: qsTr("Displays the reported flight mode state and MAVLink mode switching capability.")
        capabilityState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Selectable Flight Modes Unsupported")
        message: qsTr("Current VEGA ARIES firmware reports base_mode=0 (PreFlight) when disarmed and responds with MAV_RESULT_UNSUPPORTED to MAV_CMD_DO_SET_MODE. No selectable flight modes are exposed.")
        accentColor: VEGATheme.muted
        backgroundColor: VEGATheme.mutedSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Reported Mode Telemetry")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("Current Reported Mode")
            value: root._hasCaps && root.capabilities.currentFlightModeLabel !== ""
                       ? root.capabilities.currentFlightModeLabel
                       : qsTr("Unknown")
        }

        VEGAKeyValueRow {
            label: qsTr("Mode Switching (MAV_CMD_DO_SET_MODE)")
            detail: root._hasCaps ? root.capabilities.flightModesDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.flightModesState : VEGACapabilityModel.Unknown
        }
    }
}
