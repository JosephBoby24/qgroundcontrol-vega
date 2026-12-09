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
        title: qsTr("Firmware")
        description: qsTr("Verified MAVLink firmware identity, version, and advertised protocol capabilities.")
        capabilityState: root._hasCaps ? root.capabilities.firmwareIdentityState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        tagLabel: qsTr("Bootloader")
        title: qsTr("XMODEM-CRC RAM Loading Workflow")
        message: qsTr("VEGA ARIES v3.0 (THEJAS32) currently boots via ROM/bootloader XMODEM-CRC over UART into IRAM. In-app QGC firmware flashing is not implemented.")
        accentColor: VEGATheme.accent
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Firmware Identity")
        subtitle: qsTr("AUTOPILOT_VERSION identification fields")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.firmwareIdentityState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("Custom Firmware Identity")
            value: root._hasCaps ? root.capabilities.firmwareIdentityString : qsTr("Unknown")
            valueColor: VEGATheme.accent
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Flight Software Version")
            value: root._hasCaps ? root.capabilities.firmwareVersionString : qsTr("Unknown")
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Autopilot Classification")
            value: root._hasCaps ? root.capabilities.autopilotTypeLabel : qsTr("Unknown")
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Advertised MAVLink Capabilities")
            value: root._hasCaps ? root.capabilities.mavlinkCapabilitiesSummary : qsTr("Unknown")
            showDivider: false
        }
    }
}
