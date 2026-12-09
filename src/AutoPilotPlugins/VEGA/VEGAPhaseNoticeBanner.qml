import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Restrained engineering notice strip with thin accent rule and zero bright banner chrome.
Rectangle {
    id: root

    property string title: ""
    property string message: ""
    property string tagLabel: ""
    property color accentColor: VEGATheme.warning
    property color backgroundColor: VEGATheme.bgElevated

    implicitHeight: noticeRow.implicitHeight + VEGATheme.cardPadding * 1.1
    color: root.backgroundColor
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: 2

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 2
        color: root.accentColor
    }

    ColumnLayout {
        id: noticeRow
        anchors.fill: parent
        anchors.leftMargin: VEGATheme.cardPadding + 2
        anchors.rightMargin: VEGATheme.cardPadding
        anchors.topMargin: VEGATheme.cardPadding * 0.55
        anchors.bottomMargin: VEGATheme.cardPadding * 0.55
        spacing: ScreenTools.defaultFontPixelHeight * 0.18

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth * 0.6
            visible: root.title !== "" || root.tagLabel !== ""

            Rectangle {
                visible: root.tagLabel !== ""
                implicitWidth: tagText.implicitWidth + ScreenTools.defaultFontPixelWidth * 0.8
                implicitHeight: tagText.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.2
                color: VEGATheme.bgInset
                border.width: 1
                border.color: root.accentColor
                radius: 2

                QGCLabel {
                    id: tagText
                    anchors.centerIn: parent
                    text: root.tagLabel.toUpperCase()
                    color: root.accentColor
                    font.pointSize: ScreenTools.smallFontPointSize * 0.85
                    font.bold: true
                }
            }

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
