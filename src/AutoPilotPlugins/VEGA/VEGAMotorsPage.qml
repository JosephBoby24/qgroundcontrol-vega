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
        title: qsTr("Motors")
        description: qsTr("Reports motor output, ESC, and actuator capability state.")
        capabilityState: root._hasCaps ? root.capabilities.motorOutputState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        tagLabel: qsTr("Unsupported")
        title: qsTr("Motor Output & Actuator Control Unsupported")
        message: qsTr("Current VEGA ARIES firmware does not wire PWM motor outputs or a flight mixer path in the application loop. SERVO_OUTPUT_RAW reports safe zeros and motor testing is intentionally disabled.")
        accentColor: VEGATheme.muted
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Actuator Subsystem Status")
        subtitle: qsTr("Firmware ESC / PWM mixer inspection")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.motorOutputState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("PWM / ESC Output Path")
            detail: root._hasCaps ? root.capabilities.motorOutputDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.motorOutputState : VEGACapabilityModel.Unknown
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Motor Test Controls")
            detail: qsTr("Disabled until verified arming, failsafe, and mixer-to-PWM paths exist in firmware")
            showBadge: true
            badgeState: VEGACapabilityModel.Unsupported
            showDivider: false
        }
    }
}
