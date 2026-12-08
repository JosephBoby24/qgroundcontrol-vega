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
        title: qsTr("Power")
        description: qsTr("Displays genuinely measured battery telemetry from MAVLink SYS_STATUS.")
        capabilityState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        title: qsTr("Partial / Unavailable Power Telemetry")
        message: qsTr("Stock VEGA ARIES v3.0 hardware does not include current sensing or coulomb counting. Battery voltage is shown only when ADC measurements pass credibility checks; current and state-of-charge are not synthesized.")
        accentColor: VEGATheme.muted
        backgroundColor: VEGATheme.mutedSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Battery Telemetry")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("Measured Voltage")
            value: (root._hasCaps && root.capabilities.batteryVoltageKnown)
                       ? qsTr("%1 V").arg(root.capabilities.batteryVoltageV.toFixed(2))
                       : qsTr("Unavailable")
            detail: root._hasCaps ? root.capabilities.batteryDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown
        }

        VEGAKeyValueRow {
            label: qsTr("Battery Current")
            value: (root._hasCaps && root.capabilities.batteryCurrentKnown) ? qsTr("Available") : qsTr("Unsupported")
            showBadge: true
            badgeState: (root._hasCaps && root.capabilities.batteryCurrentKnown)
                            ? VEGACapabilityModel.Available
                            : VEGACapabilityModel.Unsupported
        }

        VEGAKeyValueRow {
            label: qsTr("Remaining Capacity (%)")
            value: (root._hasCaps && root.capabilities.batteryPercentKnown) ? qsTr("Available") : qsTr("Unsupported")
            showBadge: true
            badgeState: (root._hasCaps && root.capabilities.batteryPercentKnown)
                            ? VEGACapabilityModel.Available
                            : VEGACapabilityModel.Unsupported
        }
    }
}
