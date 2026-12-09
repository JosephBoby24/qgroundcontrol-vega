import QtQuick
import QtQuick.Layouts

import QGroundControl.Controls

/// Setup section panel with a plain heading and a neutral border, matching
/// the row-based setup panels used throughout QGC.
Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool showStatus: false
    property int statusState: 0
    property string statusLabel: ""
    property string statusObjectName: ""

    default property alias content: bodyColumn.data

    readonly property real _margins: VEGATheme.cardPadding

    implicitHeight: contentColumn.implicitHeight
    color: VEGATheme.bgSecondary
    border.width: 1
    border.color: VEGATheme.borderSubtle
    radius: ScreenTools.defaultBorderRadius * 2
    clip: true

    ColumnLayout {
        id: contentColumn
        width: parent.width
        spacing: 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.leftMargin: root._margins
            Layout.rightMargin: root._margins
            Layout.topMargin: root._margins
            Layout.bottomMargin: VEGATheme.cardHeaderPaddingV * 0.85
            spacing: VEGATheme.rowSpacing

            RowLayout {
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap
                visible: root.title !== "" || root.showStatus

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

                VEGAStatusText {
                    objectName: root.statusObjectName
                    Layout.alignment: Qt.AlignVCenter
                    capabilityState: root.statusState
                    labelOverride: root.statusLabel
                    visible: root.showStatus
                }
            }

            QGCLabel {
                Layout.fillWidth: true
                text: root.subtitle
                color: VEGATheme.textSecondary
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
                visible: root.subtitle !== ""
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: VEGATheme.borderDivider
                visible: root.title !== "" || root.subtitle !== "" || root.showStatus
            }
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
