import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Native setup page heading: compact title, description and optional inline state.
ColumnLayout {
    id: root

    property string title: ""
    property string description: ""
    property int capabilityState: 0
    property string badgeLabel: ""
    property bool showBadge: true

    Layout.fillWidth: true
    spacing: ScreenTools.defaultFontPixelHeight * 0.15

    RowLayout {
        Layout.fillWidth: true
        spacing: ScreenTools.defaultFontPixelWidth

        QGCLabel {
            Layout.fillWidth: true
            text: root.title
            color: VEGATheme.textPrimary
            font.pointSize: ScreenTools.largeFontPointSize
            font.bold: true
            elide: Text.ElideRight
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
}
