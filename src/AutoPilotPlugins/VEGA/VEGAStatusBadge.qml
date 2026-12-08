import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

Rectangle {
    id: root

    property int capabilityState: VEGACapabilityModel.Unknown
    property string labelOverride: ""

    readonly property color _fg: VEGATheme.stateColor(capabilityState)
    readonly property color _bg: VEGATheme.stateBgColor(capabilityState)
    readonly property string _text: labelOverride !== "" ? labelOverride : VEGATheme.stateLabel(capabilityState)

    implicitWidth: row.implicitWidth + ScreenTools.defaultFontPixelWidth * 2
    implicitHeight: row.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.45
    radius: height / 2
    color: _bg
    border.width: 1
    border.color: _fg

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: ScreenTools.defaultFontPixelWidth * 0.55

        Rectangle {
            width: ScreenTools.defaultFontPixelHeight * 0.45
            height: width
            radius: width / 2
            color: root._fg
        }

        QGCLabel {
            text: root._text
            color: root._fg
            font.pointSize: ScreenTools.smallFontPointSize
            font.bold: true
        }
    }
}
