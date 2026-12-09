import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Restrained rectangular status tag with uppercase text; color is strictly secondary.
Rectangle {
    id: root

    property int capabilityState: VEGACapabilityModel.Unknown
    property string labelOverride: ""

    readonly property color _fg: VEGATheme.stateColor(capabilityState)
    readonly property string _rawText: labelOverride !== "" ? labelOverride : VEGATheme.stateLabel(capabilityState)
    readonly property string _text: _rawText.toUpperCase()

    implicitWidth: Math.ceil(tagLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 1.15)
    implicitHeight: Math.max(Math.round(ScreenTools.defaultFontPixelHeight * 1.32),
                             Math.ceil(tagLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.34))
    Layout.minimumWidth: implicitWidth
    Layout.preferredWidth: implicitWidth
    Layout.minimumHeight: implicitHeight
    Layout.preferredHeight: implicitHeight
    color: VEGATheme.stateBgColor(capabilityState)
    border.width: 1
    border.color: VEGATheme.stateBorderColor(capabilityState)
    radius: 2

    QGCLabel {
        id: tagLabel
        anchors.centerIn: parent
        text: root._text
        color: root._fg
        font.pointSize: ScreenTools.smallFontPointSize * 0.92
        font.bold: true
        font.letterSpacing: 0.45
    }
}
