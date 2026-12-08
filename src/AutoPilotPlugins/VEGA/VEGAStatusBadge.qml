import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Compact QGC-style state indicator: a small dot and a short label, not a filled pill.
RowLayout {
    id: root

    property int capabilityState: VEGACapabilityModel.Unknown
    property string labelOverride: ""

    readonly property color _fg: VEGATheme.stateColor(capabilityState)
    readonly property string _text: labelOverride !== "" ? labelOverride : VEGATheme.stateLabel(capabilityState)

    spacing: ScreenTools.defaultFontPixelWidth * 0.35

    Rectangle {
        Layout.alignment: Qt.AlignVCenter
        width: Math.max(4, Math.round(ScreenTools.defaultFontPixelHeight * 0.38))
        height: width
        radius: width / 2
        color: root._fg
    }

    QGCLabel {
        Layout.alignment: Qt.AlignVCenter
        text: root._text
        color: root._fg
        font.pointSize: ScreenTools.smallFontPointSize
    }
}
