import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Setup page header: restrained title, supporting copy, and optional non-clipped status tag.
ColumnLayout {
    id: root

    property string title: ""
    property string description: ""
    property int capabilityState: 0
    property string badgeLabel: ""
    property bool showBadge: true

    Layout.fillWidth: true
    spacing: ScreenTools.defaultFontPixelHeight * 0.25

    RowLayout {
        Layout.fillWidth: true
        spacing: VEGATheme.controlGap

        QGCLabel {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.title
            color: VEGATheme.textPrimary
            font.pointSize: ScreenTools.largeFontPointSize * 0.95
            font.bold: true
            wrapMode: Text.WordWrap
        }

        VEGAStatusBadge {
            Layout.alignment: Qt.AlignVCenter
            capabilityState: root.capabilityState
            labelOverride: root.badgeLabel
            visible: root.showBadge
        }
    }

    QGCLabel {
        Layout.fillWidth: true
        text: root.description
        color: VEGATheme.textSecondary
        font.pointSize: ScreenTools.defaultFontPointSize
        wrapMode: Text.WordWrap
        visible: root.description !== ""
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: ScreenTools.defaultFontPixelHeight * 0.2
        implicitHeight: 1
        color: VEGATheme.borderDivider
    }
}
