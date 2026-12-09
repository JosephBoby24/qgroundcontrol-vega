import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Structured engineering section panel with thin border, aligned header strip, and uniform body padding.
Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool showBadge: false
    property int badgeState: 0
    property string badgeLabel: ""
    property string badgeObjectName: ""
    property bool elevated: false

    default property alias content: bodyColumn.data

    readonly property real _margins: VEGATheme.cardPadding

    implicitHeight: contentColumn.implicitHeight
    color: root.elevated ? VEGATheme.bgElevated : VEGATheme.bgSecondary
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: 2
    clip: true

    ColumnLayout {
        id: contentColumn
        width: parent.width
        spacing: 0

        Rectangle {
            id: headerBar
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + VEGATheme.cardHeaderPaddingV * 1.4
            color: VEGATheme.bgElevated
            visible: root.title !== "" || root.subtitle !== "" || root.showBadge

            RowLayout {
                id: headerRow
                anchors.fill: parent
                anchors.leftMargin: root._margins
                anchors.rightMargin: root._margins
                anchors.topMargin: VEGATheme.cardHeaderPaddingV * 0.65
                anchors.bottomMargin: VEGATheme.cardHeaderPaddingV * 0.65
                spacing: VEGATheme.controlGap

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: ScreenTools.defaultFontPixelHeight * 0.1

                    QGCLabel {
                        Layout.fillWidth: true
                        text: root.title
                        color: VEGATheme.textPrimary
                        font.pointSize: ScreenTools.defaultFontPointSize
                        font.bold: true
                        wrapMode: Text.WordWrap
                        visible: root.title !== ""
                    }

                    QGCLabel {
                        Layout.fillWidth: true
                        text: root.subtitle
                        color: VEGATheme.muted
                        font.pointSize: ScreenTools.smallFontPointSize
                        wrapMode: Text.WordWrap
                        visible: root.subtitle !== ""
                    }
                }

                VEGAStatusBadge {
                    objectName: root.badgeObjectName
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
            color: VEGATheme.borderDivider
            visible: headerBar.visible
        }

        ColumnLayout {
            id: bodyColumn
            Layout.fillWidth: true
            Layout.leftMargin: root._margins
            Layout.rightMargin: root._margins
            Layout.topMargin: VEGATheme.cardHeaderPaddingV * 0.85
            Layout.bottomMargin: VEGATheme.cardHeaderPaddingV * 0.85
            spacing: VEGATheme.cardBodySpacing
        }
    }
}
