import QtQuick

import QGroundControl
import QGroundControl.Controls

/// Neutral status text used instead of coloured status pills.
QGCLabel {
    id: root

    property int capabilityState: VEGACapabilityModel.Unknown
    property string labelOverride: ""

    text: root.labelOverride !== "" ? root.labelOverride : VEGATheme.stateLabel(root.capabilityState)
    color: VEGATheme.muted
    font.pointSize: ScreenTools.smallFontPointSize
    wrapMode: Text.WordWrap
}
