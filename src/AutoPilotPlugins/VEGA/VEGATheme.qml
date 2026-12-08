pragma Singleton

import QtQuick

import QGroundControl

QtObject {
    // Scoped VEGA ARIES aerospace dark palette
    readonly property color bgPrimary:      "#090D14"
    readonly property color bgSecondary:    "#111925"
    readonly property color bgElevated:     "#182333"
    readonly property color borderSubtle:   "#24344A"
    readonly property color borderAccent:   "#2B6E84"
    readonly property color textPrimary:    "#E8EEF7"
    readonly property color textSecondary:  "#91A0B5"
    readonly property color accentCyan:     "#00C8E8"
    readonly property color accentSubtle:   "#0E2A38"
    readonly property color success:        "#36C98F"
    readonly property color successSubtle:  "#102D27"
    readonly property color warning:        "#F2B84B"
    readonly property color warningSubtle:  "#2D2412"
    readonly property color error:          "#F06464"
    readonly property color errorSubtle:    "#32171B"
    readonly property color muted:          "#7E8FA6"
    readonly property color mutedSubtle:    "#182230"

    function stateColor(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
        case VEGACapabilityModel.Connected:
        case VEGACapabilityModel.Supported:
            return success
        case VEGACapabilityModel.NotDetected:
        case VEGACapabilityModel.NotYetVerified:
            return warning
        case VEGACapabilityModel.Unsupported:
        case VEGACapabilityModel.Unknown:
        default:
            return textSecondary
        }
    }

    function stateBgColor(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
        case VEGACapabilityModel.Connected:
        case VEGACapabilityModel.Supported:
            return successSubtle
        case VEGACapabilityModel.NotDetected:
        case VEGACapabilityModel.NotYetVerified:
            return warningSubtle
        case VEGACapabilityModel.Unsupported:
        case VEGACapabilityModel.Unknown:
        default:
            return mutedSubtle
        }
    }

    function stateLabel(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
            return qsTr("Available")
        case VEGACapabilityModel.Connected:
            return qsTr("Connected")
        case VEGACapabilityModel.Supported:
            return qsTr("Supported")
        case VEGACapabilityModel.Unsupported:
            return qsTr("Unsupported")
        case VEGACapabilityModel.NotDetected:
            return qsTr("Not detected")
        case VEGACapabilityModel.NotYetVerified:
            return qsTr("Not yet verified")
        case VEGACapabilityModel.Unknown:
        default:
            return qsTr("Unknown")
        }
    }
}
