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
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Motor Output & Actuator Control Unsupported")
        message: qsTr("Current VEGA ARIES firmware does not wire PWM motor outputs or a flight mixer path in the application loop. SERVO_OUTPUT_RAW reports safe zeros and motor testing is intentionally disabled.")
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Actuator Subsystem Status")
        subtitle: qsTr("Firmware ESC / PWM mixer inspection")

        VEGAKeyValueRow {
            label: qsTr("PWM / ESC Output Path")
            detail: root._hasCaps ? root.capabilities.motorOutputDetail : ""
            showStatus: true
            statusState: root._hasCaps ? root.capabilities.motorOutputState : VEGACapabilityModel.Unknown
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Motor Test Controls")
            detail: qsTr("Disabled until verified arming, failsafe, and mixer-to-PWM paths exist in firmware")
            showStatus: true
            statusState: VEGACapabilityModel.Unsupported
            showDivider: false
        }
    }
}
