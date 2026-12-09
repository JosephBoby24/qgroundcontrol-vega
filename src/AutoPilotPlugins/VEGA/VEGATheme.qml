pragma Singleton

import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Centralized VEGA engineering design tokens anchored to QGC's native palette.
QtObject {
    id: root

    readonly property QGCPalette palette: QGCPalette {
        colorGroupEnabled: true
    }

    // Core dark technical surfaces
    readonly property color bgPrimary: palette.window
    readonly property color bgSecondary: palette.windowPanel
    readonly property color bgElevated: palette.windowCard
    readonly property color bgInset: palette.windowInset
    readonly property color borderSubtle: palette.borderSubtle
    readonly property color borderDivider: "#20242b"
    readonly property color borderStrong: "#383e48"
    readonly property color borderAccent: palette.accent

    // Typographic hierarchy
    readonly property color textPrimary: palette.textPrimary
    readonly property color textSecondary: palette.textSecondary
    readonly property color muted: "#6c737d"

    // Accents and muted engineering status foregrounds
    readonly property color accent: palette.accent
    readonly property color accentCyan: palette.accent
    readonly property color accentSubtle: palette.accentSubtle
    readonly property color success: "#4cc38a"
    readonly property color successSubtle: "#12211b"
    readonly property color warning: "#d99b38"
    readonly property color warningSubtle: "#1f1a12"
    readonly property color error: "#e06c75"
    readonly property color errorSubtle: "#231618"
    readonly property color mutedSubtle: palette.windowPanel

    // Restrained selection treatment for navigation and option selectors
    readonly property color selection: palette.accent
    readonly property color selectionSubtle: "#162432"
    readonly property color selectionText: palette.textPrimary

    // Consistent layout and spacing tokens
    readonly property real pageMarginH: Math.round(ScreenTools.defaultFontPixelWidth * 1.6)
    readonly property real pageMarginV: Math.round(ScreenTools.defaultFontPixelHeight * 0.95)
    readonly property real sectionSpacing: Math.round(ScreenTools.defaultFontPixelHeight * 0.9)
    readonly property real cardPadding: Math.round(ScreenTools.defaultFontPixelWidth * 1.15)
    readonly property real cardHeaderPaddingV: Math.round(ScreenTools.defaultFontPixelHeight * 0.55)
    readonly property real cardBodySpacing: Math.round(ScreenTools.defaultFontPixelHeight * 0.45)
    readonly property real rowPaddingV: Math.round(ScreenTools.defaultFontPixelHeight * 0.38)
    readonly property real rowSpacing: Math.round(ScreenTools.defaultFontPixelHeight * 0.12)
    readonly property real gridGap: Math.round(ScreenTools.defaultFontPixelWidth * 1.1)
    readonly property real controlGap: Math.round(ScreenTools.defaultFontPixelWidth * 0.85)
    readonly property real keyColumnWidth: Math.round(ScreenTools.defaultFontPixelWidth * 22)
    readonly property real formLabelWidth: Math.round(ScreenTools.defaultFontPixelWidth * 16)
    readonly property real twoColBreakpoint: Math.round(ScreenTools.defaultFontPixelWidth * 124)
    readonly property real subgridBreakpoint: Math.round(ScreenTools.defaultFontPixelWidth * 74)

    function stateColor(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
        case VEGACapabilityModel.Connected:
        case VEGACapabilityModel.Supported:
            return root.success
        case VEGACapabilityModel.NotYetVerified:
            return root.warning
        case VEGACapabilityModel.NotDetected:
            return root.error
        case VEGACapabilityModel.Unsupported:
        case VEGACapabilityModel.Unknown:
        default:
            return root.textSecondary
        }
    }

    function stateBgColor(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
        case VEGACapabilityModel.Connected:
        case VEGACapabilityModel.Supported:
            return root.successSubtle
        case VEGACapabilityModel.NotYetVerified:
            return root.warningSubtle
        case VEGACapabilityModel.NotDetected:
            return root.errorSubtle
        case VEGACapabilityModel.Unsupported:
            return "#16191f"
        case VEGACapabilityModel.Unknown:
        default:
            return root.bgInset
        }
    }

    function stateBorderColor(state) {
        switch (state) {
        case VEGACapabilityModel.Available:
        case VEGACapabilityModel.Connected:
        case VEGACapabilityModel.Supported:
            return "#244738"
        case VEGACapabilityModel.NotYetVerified:
            return "#4a3a20"
        case VEGACapabilityModel.NotDetected:
            return "#4b2b30"
        case VEGACapabilityModel.Unsupported:
        case VEGACapabilityModel.Unknown:
        default:
            return root.borderSubtle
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
