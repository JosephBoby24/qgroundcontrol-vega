import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaTuning_root"

    property var activeVehicle: null
    property var capabilities: null

    readonly property bool _hasCaps: capabilities !== null

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Tuning")
        description: qsTr("Basic gains, AutoTune and in-flight tuning.")
        capabilityState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        Layout.fillWidth: true
        tagLabel: qsTr("Unsupported")
        title: qsTr("Tuning parameters are not exposed by firmware")
        message: qsTr("No PID, rate or attitude tuning parameters exist in the current firmware. Sliders and AutoTune controls below are read-only placeholders and never write to the vehicle.")
        accentColor: VEGATheme.warning
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Basic Tuning")
        subtitle: qsTr("Reference controls (disabled until firmware exposes PID/rate gains)")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown

        Repeater {
            model: [
                { label: qsTr("Roll sensitivity"), value: qsTr("Not available") },
                { label: qsTr("Pitch sensitivity"), value: qsTr("Not available") },
                { label: qsTr("Yaw sensitivity"), value: qsTr("Not available") },
                { label: qsTr("Throttle response"), value: qsTr("Not available") }
            ]

            RowLayout {
                id: tuningRow
                required property var modelData
                Layout.fillWidth: true
                spacing: VEGATheme.controlGap

                QGCLabel {
                    Layout.preferredWidth: VEGATheme.formLabelWidth
                    text: tuningRow.modelData.label
                    color: VEGATheme.textSecondary
                    font.pointSize: ScreenTools.defaultFontPointSize
                    wrapMode: Text.WordWrap
                }

                QGCSlider {
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    value: 50
                    enabled: false
                }

                QGCLabel {
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 12
                    text: tuningRow.modelData.value
                    color: VEGATheme.muted
                    font.pointSize: ScreenTools.smallFontPointSize
                    horizontalAlignment: Text.AlignRight
                }
            }
        }

        VEGAKeyValueRow {
            label: qsTr("Control loop tuning")
            detail: root._hasCaps ? root.capabilities.tuningDetail : ""
            showBadge: true
            badgeState: root._hasCaps ? root.capabilities.tuningState : VEGACapabilityModel.Unknown
            showDivider: false
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("AutoTune")
        subtitle: qsTr("Requires closed-loop controller and verified actuator mixer")
        showBadge: true
        badgeState: VEGACapabilityModel.Unsupported

        QGCLabel {
            Layout.fillWidth: true
            text: qsTr("AutoTune requires a closed-loop flight controller and a verified actuator path. Neither is available on the current VEGA ARIES firmware.")
            color: VEGATheme.textSecondary
            font.pointSize: ScreenTools.defaultFontPointSize
            wrapMode: Text.WordWrap
        }

        Flow {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCButton {
                text: qsTr("Start AutoTune")
                enabled: false
            }

            QGCButton {
                text: qsTr("Save AutoTune Results")
                enabled: false
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("In-Flight Tuning")
        subtitle: qsTr("Requires RC transmitter input and firmware gain assignment")
        showBadge: true
        badgeState: VEGACapabilityModel.Unsupported

        RowLayout {
            Layout.fillWidth: true
            spacing: VEGATheme.controlGap

            QGCLabel {
                Layout.preferredWidth: VEGATheme.formLabelWidth
                text: qsTr("Tuning channel")
                color: VEGATheme.textSecondary
            }

            QGCComboBox {
                Layout.fillWidth: true
                enabled: false
                model: [ qsTr("Unsupported") ]
                currentIndex: 0
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: VEGATheme.gridGap

            QGCCheckBox {
                text: qsTr("Roll")
                enabled: false
            }

            QGCCheckBox {
                text: qsTr("Pitch")
                enabled: false
            }

            QGCCheckBox {
                text: qsTr("Yaw")
                enabled: false
            }
        }

        QGCLabel {
            Layout.fillWidth: true
            text: qsTr("In-flight tuning is unavailable because the firmware does not implement a tunable control loop or RC transmitter input.")
            color: VEGATheme.muted
            font.pointSize: ScreenTools.smallFontPointSize
            wrapMode: Text.WordWrap
        }
    }
}
