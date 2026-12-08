import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Flat setup note with a narrow state stripe. Used sparingly for VEGA capability limits.
Rectangle {
    id: root

    property string title: ""
    property string message: ""
    property color accentColor: VEGATheme.warning
    property color backgroundColor: VEGATheme.warningSubtle

    implicitHeight: noticeColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.1
    color: root.backgroundColor
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: 0

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(3, Math.round(ScreenTools.defaultFontPixelWidth * 0.2))
        color: root.accentColor
    }

    ColumnLayout {
        id: noticeColumn
        anchors.fill: parent
        anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 0.9
        anchors.rightMargin: ScreenTools.defaultFontPixelWidth * 0.6
        anchors.topMargin: ScreenTools.defaultFontPixelHeight * 0.5
        anchors.bottomMargin: ScreenTools.defaultFontPixelHeight * 0.5
        spacing: ScreenTools.defaultFontPixelHeight * 0.15

        QGCLabel {
            Layout.fillWidth: true
            text: root.title
            color: root.accentColor
            font.pointSize: ScreenTools.defaultFontPointSize
            font.bold: true
            wrapMode: Text.WordWrap
            visible: root.title !== ""
        }

        QGCLabel {
            Layout.fillWidth: true
            text: root.message
            color: VEGATheme.textPrimary
            font.pointSize: ScreenTools.smallFontPointSize
            wrapMode: Text.WordWrap
        }
    }
}
