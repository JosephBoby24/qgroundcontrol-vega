import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaPower_root"

    property var activeVehicle: null
    property var capabilities: null
    property var telemetry: null
    property var parameterController: null

    readonly property bool _hasCaps: root.capabilities !== null
    readonly property bool _hasTelemetry: root.telemetry !== null
    readonly property var _controller: root.parameterController
                                         ? root.parameterController
                                         : (root.activeVehicle && root.activeVehicle.autopilotPlugin
                                                ? root.activeVehicle.autopilotPlugin.parameterController
                                                : null)
    readonly property var _adcPollEntry: root._controller ? root._controller.entryForName("ADC_POLL_MS") : null

    function _powerHealthToCapState(state) {
        // Matches VEGATelemetryModel::PowerHealthState (0=Unknown, 1=Normal, 2=Warning, 3=Critical, 4=NotDetected)
        switch (state) {
        case 1:
            return VEGACapabilityModel.Available
        case 2:
            return VEGACapabilityModel.NotYetVerified
        case 3:
        case 4:
            return VEGACapabilityModel.NotDetected
        case 0:
        default:
            return VEGACapabilityModel.Unknown
        }
    }

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Power & Battery")
        description: qsTr("Displays genuine ADC battery voltage from SYS_STATUS, PWR_RIP ripple, and power_mon threshold classification.")
        capabilityState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        objectName: "vegaPower_unsupportedNote"
        Layout.fillWidth: true
        tagLabel: qsTr("Hardware Limit")
        title: qsTr("Voltage-Only Hardware — Current, SoC & Battery Params Unsupported")
        message: qsTr("VEGA ARIES v3.0 has no current shunt/INA219 and never emits BATTERY_STATUS (147). SYS_STATUS reports ADC divider voltage (>= 0.50 V valid; UINT16_MAX invalid), current_battery = -1, and battery_remaining = 255. No battery or failsafe parameters exist in sensor_compat.c.")
        accentColor: VEGATheme.muted
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Measured Power Telemetry")
        subtitle: qsTr("SYS_STATUS voltage_battery and NAMED_VALUE_FLOAT PWR_RIP")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown

        VEGAKeyValueRow {
            label: qsTr("Measured Battery Voltage (ADC 4x Divider)")
            detail: root._hasCaps ? root.capabilities.batteryDetail : qsTr("Awaiting SYS_STATUS battery telemetry")
            valueObjectName: "vegaPower_voltageValue"
            value: {
                if (root._hasTelemetry && root.telemetry.batteryVoltageValid) {
                    return qsTr("%1 V").arg(root.telemetry.batteryVoltageV.toFixed(2))
                }
                if (root._hasCaps && root.capabilities.batteryVoltageKnown) {
                    return qsTr("%1 V").arg(root.capabilities.batteryVoltageV.toFixed(2))
                }
                return qsTr("Unavailable")
            }
            valueColor: ((root._hasTelemetry && root.telemetry.batteryVoltageValid) ||
                         (root._hasCaps && root.capabilities.batteryVoltageKnown))
                            ? VEGATheme.accent
                            : VEGATheme.muted
            showBadge: true
            badgeObjectName: "vegaPower_voltageBadge"
            badgeState: root._hasCaps ? root.capabilities.batteryState : VEGACapabilityModel.Unknown
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Power Rail Ripple (PWR_RIP)")
            detail: qsTr("Peak-to-peak ripple reported via NAMED_VALUE_FLOAT PWR_RIP")
            valueObjectName: "vegaPower_rippleValue"
            value: (root._hasTelemetry && root.telemetry.powerRippleValid)
                       ? qsTr("%1 mV").arg(root.telemetry.powerRippleMv.toFixed(1))
                       : qsTr("Unavailable")
            valueColor: (root._hasTelemetry && root.telemetry.powerRippleValid)
                            ? VEGATheme.textPrimary
                            : VEGATheme.muted
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("ADC Sampling Period (ADC_POLL_MS · Read-Only)")
            value: (root._adcPollEntry && root._adcPollEntry.presentOnVehicle)
                       ? root._adcPollEntry.confirmedDisplayValue
                       : qsTr("Unavailable")
            detail: qsTr("12-bit 3.3 V ADC with 4.0x divider (13.20 V full-scale)")
            showDivider: false
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Firmware power_mon Threshold Reference (QGC View)")
        subtitle: qsTr("Compile-time thresholds from health/power_mon.h compared against live voltage and ripple")

        VEGAKeyValueRow {
            label: qsTr("Live Threshold Classification")
            detail: root._hasTelemetry
                        ? root.telemetry.powerHealthDetail
                        : qsTr("Awaiting SYS_STATUS power telemetry")
            showBadge: true
            badgeObjectName: "vegaPower_thresholdStatusBadge"
            badgeState: root._hasTelemetry
                            ? root._powerHealthToCapState(root.telemetry.powerHealthState)
                            : VEGACapabilityModel.Unknown
            badgeLabel: root._hasTelemetry ? root.telemetry.powerHealthLabel : ""
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Warning Low / Critical Low Voltage")
            value: qsTr("10.50 V / 9.90 V")
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Warning High / Critical High Voltage")
            value: qsTr("12.75 V / 13.05 V")
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Maximum Ripple Threshold")
            value: qsTr("600 mV")
            showDivider: false
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Unsupported Power Telemetry & Calibration")
        subtitle: qsTr("Hardware and parameter paths absent in current VEGA ARIES firmware")
        showBadge: true
        badgeState: VEGACapabilityModel.Unsupported

        VEGAKeyValueRow {
            label: qsTr("Battery Current (A) & Consumed (mAh)")
            detail: qsTr("SYS_STATUS.current_battery = -1 (no current shunt / INA219)")
            showBadge: true
            badgeObjectName: "vegaPower_currentBadge"
            badgeState: (root._hasCaps && root.capabilities.batteryCurrentKnown)
                            ? VEGACapabilityModel.Available
                            : VEGACapabilityModel.Unsupported
            showDivider: true
        }

        VEGAKeyValueRow {
            label: qsTr("Remaining Capacity (%) / Power (W) / Cell Voltages")
            detail: qsTr("SYS_STATUS.battery_remaining = 255; BATTERY_STATUS (147) not emitted")
            showBadge: true
            badgeObjectName: "vegaPower_percentBadge"
            badgeState: (root._hasCaps && root.capabilities.batteryPercentKnown)
                            ? VEGACapabilityModel.Available
                            : VEGACapabilityModel.Unsupported
            showDivider: false
        }

        Flow {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCButton {
                text: qsTr("Calibrate Voltage Divider")
                enabled: false
            }

            QGCButton {
                text: qsTr("Configure Battery Failsafe")
                enabled: false
            }

            VEGAStatusBadge {
                capabilityState: VEGACapabilityModel.Unsupported
            }
        }
    }
}
