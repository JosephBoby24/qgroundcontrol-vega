import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Flat QGC setup panel: rectangular body, grey header bar, subtle separator.
Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool showBadge: false
    property int badgeState: 0
    property string badgeLabel: ""
    property bool elevated: false

    default property alias content: bodyColumn.data

    readonly property real _margins: ScreenTools.defaultFontPixelHeight * 0.55

    implicitHeight: contentColumn.implicitHeight
    color: VEGATheme.bgSecondary
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: 0

    ColumnLayout {
        id: contentColumn
        width: parent.width
        spacing: 0

        Rectangle {
            id: headerBar
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + root._margins * 1.2
            color: VEGATheme.bgElevated
            visible: root.title !== "" || root.showBadge

            RowLayout {
                id: headerRow
                anchors.fill: parent
                anchors.leftMargin: root._margins
                anchors.rightMargin: root._margins
                spacing: ScreenTools.defaultFontPixelWidth

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    QGCLabel {
                        Layout.fillWidth: true
                        text: root.title
                        color: VEGATheme.textPrimary
                        font.pointSize: ScreenTools.defaultFontPointSize
                        font.bold: true
                        elide: Text.ElideRight
                        visible: root.title !== ""
                    }

                    QGCLabel {
                        Layout.fillWidth: true
                        text: root.subtitle
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.smallFontPointSize
                        elide: Text.ElideRight
                        visible: root.subtitle !== ""
                    }
                }

                VEGAStatusBadge {
                    Layout.alignment: Qt.AlignVCenter
                    capabilityState: root.badgeState
                    labelOverride: root.badgeLabel
                    visible: root.showBadge
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: VEGATheme.borderSubtle
            visible: headerBar.visible
        }

        ColumnLayout {
            id: bodyColumn
            Layout.fillWidth: true
            Layout.margins: root._margins
            spacing: ScreenTools.defaultFontPixelHeight * 0.4
        }
    }
}
