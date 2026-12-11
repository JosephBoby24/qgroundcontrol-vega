import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Setup page header: page title, supporting copy and a divider.
ColumnLayout {
    id: root

    property string title: ""
    property string description: ""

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

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: ScreenTools.defaultFontPixelHeight * 0.2
        implicitHeight: 1
        color: VEGATheme.borderDivider
    }
}
