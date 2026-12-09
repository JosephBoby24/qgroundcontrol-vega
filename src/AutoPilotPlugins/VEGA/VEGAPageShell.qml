import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl.Controls

QGCFlickable {
    id: root

    default property alias content: innerColumn.data

    contentWidth: width
    contentHeight: innerColumn.implicitHeight + VEGATheme.pageMarginV * 2
    flickableDirection: Flickable.VerticalFlick
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    ScrollBar.vertical: ScrollBar {
        policy: ScrollBar.AsNeeded
    }

    ColumnLayout {
        id: innerColumn
        width: Math.max(0, root.width - VEGATheme.pageMarginH * 2)
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: VEGATheme.pageMarginV
        anchors.leftMargin: VEGATheme.pageMarginH
        spacing: VEGATheme.sectionSpacing
    }
}
