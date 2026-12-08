import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

Rectangle {
    id: root

    property string title: ""
    property string description: ""
    property int capabilityState: 0
    property string badgeLabel: ""

    implicitHeight: headerLayout.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.5
    color: VEGATheme.bgSecondary
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: ScreenTools.defaultBorderRadius * 1.5

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: ScreenTools.defaultFontPixelWidth * 0.35
        radius: ScreenTools.defaultBorderRadius
        color: VEGATheme.accentCyan
    }

    RowLayout {
        id: headerLayout
        anchors.fill: parent
        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.85
        anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 1.4
        spacing: ScreenTools.defaultFontPixelWidth * 1.5

        ColumnLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelHeight * 0.25

            QGCLabel {
                Layout.fillWidth: true
                text: root.title
                color: VEGATheme.textPrimary
                font.pointSize: ScreenTools.largeFontPointSize
                font.bold: true
                wrapMode: Text.WordWrap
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

        VEGAStatusBadge {
            capabilityState: root.capabilityState
            labelOverride: root.badgeLabel
        }
    }
}
