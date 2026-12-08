import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

Rectangle {
    id: root

    property string title: ""
    property string message: ""
    property color accentColor: VEGATheme.warning
    property color backgroundColor: VEGATheme.warningSubtle

    implicitHeight: noticeColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.4
    color: backgroundColor
    border.width: 1
    border.color: accentColor
    radius: ScreenTools.defaultBorderRadius * 1.25

    ColumnLayout {
        id: noticeColumn
        anchors.fill: parent
        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.75
        spacing: ScreenTools.defaultFontPixelHeight * 0.25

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
