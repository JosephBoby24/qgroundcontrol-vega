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
        title: qsTr("Safety & Arming")
        description: qsTr("Displays arming policy and pre-arm safety check capability.")
        capabilityState: root._hasCaps ? root.capabilities.armingState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Arming & Safety Checks Unsupported in Current Firmware")
        message: qsTr("MAV_CMD_COMPONENT_ARM_DISARM is explicitly denied (MAV_RESULT_DENIED) because no actuator path is wired. Pre-arm checks, RC loss failsafes, and battery failsafe actions are not yet implemented.")
        accentColor: VEGATheme.muted
        backgroundColor: VEGATheme.mutedSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Safety Subsystem State")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.armingState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("Arm / Disarm State Machine")
            detail: root._hasCaps ? root.capabilities.armingDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.armingState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("RC / Battery Failsafe Actions")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported
        }
    }
}
