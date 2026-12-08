import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

QGCFlickable {
    id: root

    default property alias content: innerColumn.data

    contentWidth: width
    contentHeight: innerColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 2
    flickableDirection: Flickable.VerticalFlick
    clip: true

    ColumnLayout {
        id: innerColumn
        width: root.width - ScreenTools.defaultFontPixelWidth * 2
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: ScreenTools.defaultFontPixelHeight * 0.5
        anchors.leftMargin: ScreenTools.defaultFontPixelWidth
        spacing: ScreenTools.defaultFontPixelHeight * 0.9
    }
}
