import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Restrained information panel with a neutral surface and a subtle QGC blue rule.
Rectangle {
    id: root

    property string title: ""
    property string message: ""

    implicitHeight: noticeColumn.implicitHeight + VEGATheme.cardPadding * 1.1
    color: VEGATheme.bgSecondary
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: ScreenTools.defaultBorderRadius * 2

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 2
        color: VEGATheme.accent
    }

    ColumnLayout {
        id: noticeColumn
        anchors.fill: parent
        anchors.leftMargin: VEGATheme.cardPadding + 2
        anchors.rightMargin: VEGATheme.cardPadding
        anchors.topMargin: VEGATheme.cardPadding * 0.55
        anchors.bottomMargin: VEGATheme.cardPadding * 0.55
        spacing: ScreenTools.defaultFontPixelHeight * 0.18

        QGCLabel {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: root.title
            color: VEGATheme.textPrimary
            font.pointSize: ScreenTools.defaultFontPointSize
            font.bold: true
            wrapMode: Text.WordWrap
            visible: root.title !== ""
        }

        QGCLabel {
            Layout.fillWidth: true
            text: root.message
            color: VEGATheme.textSecondary
            font.pointSize: ScreenTools.smallFontPointSize
            wrapMode: Text.WordWrap
        }
    }
}
