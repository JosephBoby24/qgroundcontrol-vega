import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl.Controls

/// Aligned two-column technical field row with wrapping, optional neutral status
/// text, and a hover tooltip.
ColumnLayout {
    id: root

    property string label: ""
    property string value: ""
    property string detail: ""
    property bool showStatus: false
    property int statusState: 0
    property string statusLabel: ""
    property color valueColor: VEGATheme.textPrimary
    property real labelColumnWidth: VEGATheme.keyColumnWidth
    property int valueAlignment: Text.AlignLeft
    property bool showDivider: false
    property bool elideValue: false
    property string valueObjectName: ""
    property string statusObjectName: ""

    readonly property real _labelWidth: Math.max(ScreenTools.defaultFontPixelWidth * 12, root.labelColumnWidth)

    Layout.fillWidth: true
    spacing: VEGATheme.rowPaddingV

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: VEGATheme.gridGap
        rowSpacing: VEGATheme.rowSpacing

        ColumnLayout {
            Layout.preferredWidth: root._labelWidth
            Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 12
            Layout.maximumWidth: root._labelWidth
            Layout.alignment: Qt.AlignTop
            spacing: VEGATheme.rowSpacing

            QGCLabel {
                Layout.fillWidth: true
                text: root.label
                color: VEGATheme.textSecondary
                font.pointSize: ScreenTools.defaultFontPointSize
                wrapMode: Text.WordWrap
            }

            QGCLabel {
                Layout.fillWidth: true
                text: root.detail
                color: VEGATheme.muted
                font.pointSize: ScreenTools.smallFontPointSize
                wrapMode: Text.WordWrap
                visible: root.detail !== ""
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignTop
            spacing: VEGATheme.controlGap
            visible: root.value !== "" || root.showStatus

            QGCLabel {
                id: valueLabel
                objectName: root.valueObjectName
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.minimumWidth: 0
                Layout.alignment: Qt.AlignVCenter
                text: root.value
                color: root.valueColor
                font.pointSize: ScreenTools.defaultFontPointSize
                font.bold: true
                wrapMode: root.elideValue ? Text.NoWrap : Text.WordWrap
                elide: root.elideValue ? Text.ElideRight : Text.ElideNone
                maximumLineCount: root.elideValue ? 1 : 6
                horizontalAlignment: root.valueAlignment
                visible: root.value !== ""

                HoverHandler {
                    id: valueHover
                    enabled: root.value !== "" && (valueLabel.truncated || root.detail !== "")
                }

                ToolTip.visible: valueHover.hovered && (valueLabel.truncated || (root.value.length > 48))
                ToolTip.delay: 350
                ToolTip.text: root.value
            }

            Item {
                Layout.fillWidth: true
                visible: root.value === "" && root.showStatus
            }

            VEGAStatusText {
                objectName: root.statusObjectName
                Layout.alignment: Qt.AlignVCenter
                capabilityState: root.statusState
                labelOverride: root.statusLabel
                visible: root.showStatus
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: VEGATheme.borderDivider
        visible: root.showDivider
    }
}
