pragma Singleton

import QtQuick

import QGroundControl

/// VEGA setup pages use the stock QGC palette. The aliases below keep the existing page
/// bindings intact while removing the former cyan/card design language.
QtObject {
    id: root

    readonly property QGCPalette palette: QGCPalette {
        colorGroupEnabled: true
    }

    readonly property color bgPrimary: palette.window
    readonly property color bgSecondary: palette.windowPanel
    readonly property color bgElevated: palette.windowCard
    readonly property color borderSubtle: palette.borderSubtle
    readonly property color borderAccent: palette.accent
    readonly property color textPrimary: palette.textPrimary
    readonly property color textSecondary: palette.textSecondary
    readonly property color accent: palette.accent
    readonly property color accentCyan: palette.accent
    readonly property color accentSubtle: palette.accentSubtle
    readonly property color success: palette.successText
    readonly property color successSubtle: palette.windowCard
    readonly property color warning: palette.warningText
    readonly property color warningSubtle: palette.windowCard
    readonly property color error: palette.errorText
    readonly property color errorSubtle: palette.windowCard
    readonly property color muted: palette.textSecondary
    readonly property color mutedSubtle: palette.windowPanel

    // Classic QGC selected-row treatment.
    readonly property color selection: "#e6dda0"
    readonly property color selectionSubtle: "#2f2d22"
    readonly property color selectionText: "#1d2025"

    function stateColor(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
        case VEGACapabilityModel.Connected:
        case VEGACapabilityModel.Supported:
            return palette.successText
        case VEGACapabilityModel.NotDetected:
        case VEGACapabilityModel.NotYetVerified:
            return palette.warningText
        case VEGACapabilityModel.Unsupported:
        case VEGACapabilityModel.Unknown:
        default:
            return palette.textSecondary
        }
    }

    function stateBgColor(state) {
        return palette.windowCard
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
