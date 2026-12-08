import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

RowLayout {
    id: root

    property string label: ""
    property string value: ""
    property string detail: ""
    property bool showBadge: false
    property int badgeState: 0
    property string badgeLabel: ""
    property color valueColor: VEGATheme.textPrimary

    Layout.fillWidth: true
    spacing: ScreenTools.defaultFontPixelWidth

    ColumnLayout {
        Layout.fillWidth: true
        spacing: ScreenTools.defaultFontPixelHeight * 0.1

        QGCLabel {
            Layout.fillWidth: true
            text: root.label
            color: VEGATheme.textSecondary
            font.pointSize: ScreenTools.defaultFontPointSize
            wrapMode: Text.WordWrap
        }

        QGCLabel {
            Layout.fillWidth: true
            text: root.detail
            color: VEGATheme.muted
            font.pointSize: ScreenTools.smallFontPointSize
            wrapMode: Text.WordWrap
            visible: root.detail !== ""
        }
    }

    QGCLabel {
        text: root.value
        color: root.valueColor
        font.pointSize: ScreenTools.defaultFontPointSize
        font.bold: true
        horizontalAlignment: Text.AlignRight
        visible: root.value !== ""
    }

    VEGAStatusBadge {
        capabilityState: root.badgeState
        labelOverride: root.badgeLabel
        visible: root.showBadge
    }
}
