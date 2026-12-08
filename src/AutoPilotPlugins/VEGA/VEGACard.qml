import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool showBadge: false
    property int badgeState: 0
    property string badgeLabel: ""
    property bool elevated: false

    default property alias content: bodyColumn.data

    implicitHeight: outerColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 2
    color: elevated ? VEGATheme.bgElevated : VEGATheme.bgSecondary
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: ScreenTools.defaultBorderRadius * 1.5

    ColumnLayout {
        id: outerColumn
        anchors.fill: parent
        anchors.margins: ScreenTools.defaultFontPixelHeight
        spacing: ScreenTools.defaultFontPixelHeight * 0.75

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth
            visible: root.title !== "" || root.showBadge

            ColumnLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelHeight * 0.15

                QGCLabel {
                    Layout.fillWidth: true
                    text: root.title
                    color: VEGATheme.textPrimary
                    font.pointSize: ScreenTools.mediumFontPointSize
                    font.bold: true
                    wrapMode: Text.WordWrap
                    visible: root.title !== ""
                }

                QGCLabel {
                    Layout.fillWidth: true
                    text: root.subtitle
                    color: VEGATheme.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                    wrapMode: Text.WordWrap
                    visible: root.subtitle !== ""
                }
            }

            VEGAStatusBadge {
                capabilityState: root.badgeState
                labelOverride: root.badgeLabel
                visible: root.showBadge
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: VEGATheme.borderSubtle
            visible: root.title !== "" || root.showBadge
        }

        ColumnLayout {
            id: bodyColumn
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelHeight * 0.5
        }
    }
}
