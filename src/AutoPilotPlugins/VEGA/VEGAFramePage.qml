import QtQuick
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

VEGAPageShell {
    id: root
    objectName: "vegaFrame_root"

    property var activeVehicle: null
    property var capabilities: null
    property var parameterController: null

    readonly property var _controller: parameterController
                                         ? parameterController
                                         : (activeVehicle && activeVehicle.autopilotPlugin
                                                ? activeVehicle.autopilotPlugin.parameterController
                                                : null)
    readonly property var _frameClassEntry: _controller ? _controller.entryForName("FRAME_CLASS") : null
    readonly property var _frameTypeEntry: _controller ? _controller.entryForName("FRAME_TYPE") : null
    readonly property bool _hasCaps: capabilities !== null
    readonly property bool _paramsConfirmed: _hasCaps && capabilities.frameParamState === VEGACapabilityModel.Available

    readonly property int _confirmedType: _frameTypeEntry && _frameTypeEntry.presentOnVehicle
                                              ? _frameTypeEntry.confirmedValue
                                              : (_paramsConfirmed ? capabilities.frameTypeValue : -1)
    readonly property int _draftType: _frameTypeEntry
                                          ? Number(_frameTypeEntry.draftText)
                                          : _confirmedType

    VEGAPageHeader {
        Layout.fillWidth: true
        title: qsTr("Frame Configuration")
        description: qsTr("Configures VEGA ARIES FRAME_CLASS and FRAME_TYPE parameters in active firmware RAM.")
        capabilityState: root._hasCaps ? root.capabilities.frameParamState : VEGACapabilityModel.Unknown
    }

    VEGAPhaseNoticeBanner {
        objectName: "vegaFrame_ramBanner"
        Layout.fillWidth: true
        title: qsTr("RAM-Only Frame Configuration — No Motor Mixer / Flash Persistence")
        message: qsTr("VEGA ARIES currently accepts Quad (1) with Plus (0) or X (1) in volatile RAM only; frame settings reset to defaults on reboot. Motor output and operational mixer capabilities are not implemented yet.")
        accentColor: VEGATheme.warning
        backgroundColor: VEGATheme.warningSubtle
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Confirmed Active Frame State")
        showBadge: true
        badgeState: root._hasCaps ? root.capabilities.frameParamState : VEGACapabilityModel.Unknown

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth * 2

            Rectangle {
                Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 7
                Layout.preferredHeight: ScreenTools.defaultFontPixelHeight * 7
                color: VEGATheme.bgElevated
                border.width: 1
                border.color: VEGATheme.borderSubtle
                radius: ScreenTools.defaultBorderRadius
                visible: root._paramsConfirmed && (root._confirmedType === 0 || root._confirmedType === 1)

                QGCColoredImage {
                    objectName: "vegaFrame_airframeSvg"
                    anchors.centerIn: parent
                    width: parent.width * 0.72
                    height: width
                    color: VEGATheme.accentCyan
                    fillMode: Image.PreserveAspectFit
                    source: root._confirmedType === 0
                                ? "/qmlimages/Airframe/QuadRotorPlus.svg"
                                : "/qmlimages/Airframe/QuadRotorX.svg"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: ScreenTools.defaultFontPixelHeight * 0.5

                VEGAKeyValueRow {
                    label: qsTr("FRAME_CLASS (Confirmed)")
                    value: root._hasCaps ? root.capabilities.frameClassLabel : qsTr("Unknown")
                    detail: qsTr("Firmware currently permits Quad (1) only; non-Quad values are rejected.")
                }

                VEGAKeyValueRow {
                    label: qsTr("FRAME_TYPE (Confirmed)")
                    value: root._hasCaps ? root.capabilities.frameTypeLabel : qsTr("Unknown")
                    detail: qsTr("Updates only after firmware confirms PARAM_VALUE.")
                }

                VEGAKeyValueRow {
                    label: qsTr("Operational Mixer / Motor Path")
                    detail: root._hasCaps ? root.capabilities.frameDetail : ""
                    showBadge: true
                    badgeState: root._hasCaps ? root.capabilities.frameOperationalState : VEGACapabilityModel.Unknown
                }
            }
        }
    }

    VEGACard {
        Layout.fillWidth: true
        title: qsTr("Select Quadrotor Geometry (FRAME_TYPE)")
        showBadge: false

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth * 1.5

            // Plus (0) Card
            Rectangle {
                objectName: "vegaFrame_selectPlus"
                Layout.fillWidth: true
                implicitHeight: plusColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.5
                color: root._draftType === 0 ? VEGATheme.accentSubtle : VEGATheme.bgElevated
                border.width: root._draftType === 0 ? 2 : 1
                border.color: root._draftType === 0 ? VEGATheme.accentCyan : VEGATheme.borderSubtle
                radius: ScreenTools.defaultBorderRadius * 1.25

                MouseArea {
                    anchors.fill: parent
                    enabled: root._controller !== null && !root._controller.writeInProgress
                    onClicked: {
                        if (root._controller) {
                            root._controller.setDraftText("FRAME_TYPE", "0")
                        }
                    }
                }

                ColumnLayout {
                    id: plusColumn
                    anchors.centerIn: parent
                    spacing: ScreenTools.defaultFontPixelHeight * 0.4

                    QGCColoredImage {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 4.5
                        Layout.preferredHeight: Layout.preferredWidth
                        source: "/qmlimages/Airframe/QuadRotorPlus.svg"
                        color: root._draftType === 0 ? VEGATheme.accentCyan : VEGATheme.textSecondary
                        fillMode: Image.PreserveAspectFit
                    }

                    QGCLabel {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Quad Plus (0)")
                        color: VEGATheme.textPrimary
                        font.bold: true
                    }

                    QGCLabel {
                        Layout.alignment: Qt.AlignHCenter
                        text: root._confirmedType === 0 ? qsTr("Active in RAM") : qsTr("Draft / Option")
                        color: root._confirmedType === 0 ? VEGATheme.success : VEGATheme.textSecondary
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }
            }

            // X (1) Card
            Rectangle {
                objectName: "vegaFrame_selectX"
                Layout.fillWidth: true
                implicitHeight: xColumn.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.5
                color: root._draftType === 1 ? VEGATheme.accentSubtle : VEGATheme.bgElevated
                border.width: root._draftType === 1 ? 2 : 1
                border.color: root._draftType === 1 ? VEGATheme.accentCyan : VEGATheme.borderSubtle
                radius: ScreenTools.defaultBorderRadius * 1.25

                MouseArea {
                    anchors.fill: parent
                    enabled: root._controller !== null && !root._controller.writeInProgress
                    onClicked: {
                        if (root._controller) {
                            root._controller.setDraftText("FRAME_TYPE", "1")
                        }
                    }
                }

                ColumnLayout {
                    id: xColumn
                    anchors.centerIn: parent
                    spacing: ScreenTools.defaultFontPixelHeight * 0.4

                    QGCColoredImage {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 4.5
                        Layout.preferredHeight: Layout.preferredWidth
                        source: "/qmlimages/Airframe/QuadRotorX.svg"
                        color: root._draftType === 1 ? VEGATheme.accentCyan : VEGATheme.textSecondary
                        fillMode: Image.PreserveAspectFit
                    }

                    QGCLabel {
                        Layout.alignment: Qt.AlignHCenter
                        text: qsTr("Quad X (1)")
                        color: VEGATheme.textPrimary
                        font.bold: true
                    }

                    QGCLabel {
                        Layout.alignment: Qt.AlignHCenter
                        text: root._confirmedType === 1 ? qsTr("Active in RAM") : qsTr("Draft / Option")
                        color: root._confirmedType === 1 ? VEGATheme.success : VEGATheme.textSecondary
                        font.pointSize: ScreenTools.smallFontPointSize
                    }
                }
            }
        }

        QGCLabel {
            objectName: "vegaFrame_statusMessage"
            Layout.fillWidth: true
            visible: root._frameTypeEntry !== null && root._frameTypeEntry.statusMessage !== ""
            text: root._frameTypeEntry ? root._frameTypeEntry.statusMessage : ""
            color: (root._frameTypeEntry &&
                    (root._frameTypeEntry.writeState === VEGAParameterController.WriteState.WriteRejected ||
                     root._frameTypeEntry.writeState === VEGAParameterController.WriteState.WriteTimedOut ||
                     root._frameTypeEntry.writeState === VEGAParameterController.WriteState.ConnectionLost))
                       ? VEGATheme.error
                       : VEGATheme.textPrimary
            font.pointSize: ScreenTools.defaultFontPointSize
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: ScreenTools.defaultFontPixelWidth

            QGCButton {
                objectName: "vegaFrame_applyButton"
                text: qsTr("Apply Frame to RAM")
                primary: true
                enabled: root._controller !== null &&
                         root._frameTypeEntry !== null &&
                         root._frameTypeEntry.presentOnVehicle &&
                         root._frameTypeEntry.dirty &&
                         root._frameTypeEntry.draftValid &&
                         !root._controller.writeInProgress
                onClicked: {
                    if (root._controller) {
                        root._controller.applyParameter("FRAME_TYPE")
                    }
                }
            }

            QGCButton {
                objectName: "vegaFrame_revertButton"
                text: qsTr("Revert")
                enabled: root._controller !== null &&
                         root._frameTypeEntry !== null &&
                         root._frameTypeEntry.dirty &&
                         !root._controller.writeInProgress
                onClicked: {
                    if (root._controller) {
                        root._controller.revertDraft("FRAME_TYPE")
                    }
                }
            }

            QGCButton {
                objectName: "vegaFrame_retryButton"
                text: qsTr("Retry")
                visible: root._frameTypeEntry !== null &&
                         (root._frameTypeEntry.writeState === VEGAParameterController.WriteState.WriteTimedOut ||
                          root._frameTypeEntry.writeState === VEGAParameterController.WriteState.ConnectionLost ||
                          root._frameTypeEntry.writeState === VEGAParameterController.WriteState.WriteRejected)
                enabled: root._controller !== null &&
                         root._frameTypeEntry !== null &&
                         root._frameTypeEntry.draftValid &&
                         !root._controller.writeInProgress
                onClicked: {
                    if (root._controller) {
                        root._controller.retryWrite("FRAME_TYPE")
                    }
                }
            }
        }
    }
}
