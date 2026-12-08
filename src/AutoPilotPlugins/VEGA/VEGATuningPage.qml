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
        title: qsTr("Tuning")
        description: qsTr("Placeholder foundation for future PID and flight-control loop tuning.")
        capabilityState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Tuning Parameters Not Yet Exposed")
        message: qsTr("Supported PID, rate, and attitude tuning parameters will be exposed here in a later implementation phase once the firmware flight-control loop is integrated and verified.")
        accentColor: VEGATheme.muted
        backgroundColor: VEGATheme.mutedSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Control Loop Tuning Status")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("PID / Rate Tuning Parameters")
            detail: root._hasCaps ? root.capabilities.tuningDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown
        }
    }
}
