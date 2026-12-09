pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

/// Single RAM-only VEGA parameter editor row. Flat technical layout with clean divider.
Rectangle {
    id: root

    property var parameterController: null
    property var activeVehicle: null
    property string paramName: ""
    property bool showRamBadge: true
    property bool showDescription: true

    readonly property var _controller: root.parameterController
                                         ? root.parameterController
                                         : (root.activeVehicle && root.activeVehicle.autopilotPlugin
                                                ? root.activeVehicle.autopilotPlugin.parameterController
                                                : null)
    readonly property var _entry: (root._controller && root.paramName !== "")
                                    ? root._controller.entryForName(root.paramName)
                                    : null
    readonly property bool _canEdit: root._controller !== null &&
                                     root._entry !== null &&
                                     !root._entry.readOnly &&
                                     root._entry.presentOnVehicle &&
                                     !root._controller.writeInProgress

    function _writeStateColor(state) {
        switch (state) {
        case VEGAParameterController.WriteState.WriteConfirmed:
            return VEGATheme.success
        case VEGAParameterController.WriteState.ModifiedLocally:
        case VEGAParameterController.WriteState.WritePending:
            return VEGATheme.warning
        case VEGAParameterController.WriteState.WriteRejected:
        case VEGAParameterController.WriteState.WriteTimedOut:
        case VEGAParameterController.WriteState.ConnectionLost:
            return VEGATheme.error
        case VEGAParameterController.WriteState.Loaded:
        default:
            return VEGATheme.textSecondary
        }
    }

    implicitHeight: rowCol.implicitHeight + VEGATheme.cardHeaderPaddingV * 1.3
    color: "transparent"
    border.width: 0
    radius: 0

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: VEGATheme.borderDivider
    }

    ColumnLayout {
        id: rowCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: VEGATheme.cardHeaderPaddingV * 0.65
        anchors.bottomMargin: VEGATheme.cardHeaderPaddingV * 0.65
        spacing: VEGATheme.cardBodySpacing * 0.8

        RowLayout {
            Layout.fillWidth: true
            spacing: VEGATheme.gridGap

            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: VEGATheme.rowSpacing

                Flow {
                    Layout.fillWidth: true
                    spacing: ScreenTools.defaultFontPixelWidth * 0.6

                    QGCLabel {
                        text: root.paramName
                        color: VEGATheme.textPrimary
                        font.pointSize: ScreenTools.defaultFontPointSize
                        font.bold: true
                    }

                    QGCLabel {
                        visible: root.showRamBadge && (!root._entry || root._entry.volatileStorage)
                        text: qsTr("RAM-ONLY")
                        color: VEGATheme.warning
                        font.pointSize: ScreenTools.smallFontPointSize * 0.92
                        font.bold: true
                    }

                    QGCLabel {
                        visible: root._entry !== null && root._entry.readOnly
                        text: qsTr("READ-ONLY")
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.smallFontPointSize * 0.92
                        font.bold: true
                    }

                    QGCLabel {
                        visible: root._entry !== null &&
                                 (root._entry.dirty ||
                                  root._entry.writeState !== VEGAParameterController.WriteState.Loaded)
                        text: root._entry ? root._entry.writeStateLabel : ""
                        color: root._entry ? root._writeStateColor(root._entry.writeState) : VEGATheme.textSecondary
                        font.pointSize: ScreenTools.smallFontPointSize * 0.92
                        font.bold: true
                    }
                }

                QGCLabel {
                    Layout.fillWidth: true
                    visible: root.showDescription && text !== ""
                    text: root._entry ? root._entry.shortDescription : ""
                    color: VEGATheme.textSecondary
                    font.pointSize: ScreenTools.smallFontPointSize
                    wrapMode: Text.WordWrap
                }

                QGCLabel {
                    Layout.fillWidth: true
                    visible: root._entry !== null
                    text: {
                        if (!root._entry) {
                            return ""
                        }
                        const rangeText = qsTr("Range: [%1 .. %2] · Default: %3")
                                              .arg(root._entry.minValue)
                                              .arg(root._entry.maxValue)
                                              .arg(root._entry.defaultValue)
                        return root._entry.units !== ""
                                   ? qsTr("%1 · Units: %2").arg(rangeText).arg(root._entry.units)
                                   : rangeText
                    }
                    color: VEGATheme.muted
                    font.pointSize: ScreenTools.smallFontPointSize
                    wrapMode: Text.WordWrap
                }
            }

            ColumnLayout {
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                spacing: 0

                QGCLabel {
                    Layout.alignment: Qt.AlignRight
                    text: qsTr("Confirmed RAM")
                    color: VEGATheme.muted
                    font.pointSize: ScreenTools.smallFontPointSize
                }

                QGCLabel {
                    objectName: root.objectName !== "" ? root.objectName + "_confirmedValue" : ""
                    Layout.alignment: Qt.AlignRight
                    text: root._entry && root._entry.presentOnVehicle
                              ? root._entry.confirmedDisplayValue
                              : qsTr("Unavailable")
                    color: (root._entry && root._entry.presentOnVehicle)
                               ? VEGATheme.accent
                               : VEGATheme.muted
                    font.pointSize: ScreenTools.defaultFontPointSize
                    font.bold: true
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root._entry !== null && !root._entry.readOnly
            spacing: VEGATheme.controlGap

            QGCComboBox {
                objectName: root.objectName !== "" ? root.objectName + "_combo" : ""
                Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 20
                visible: root._entry !== null && root._entry.hasEnumValues
                enabled: root._canEdit
                model: {
                    if (!root._entry || !root._entry.hasEnumValues) {
                        return []
                    }
                    const opts = root._entry.enumOptions
                    const items = []
                    for (let i = 0; i < opts.length; ++i) {
                        items.push(opts[i].label + " (" + opts[i].value + ")")
                    }
                    return items
                }
                currentIndex: {
                    if (!root._entry || !root._entry.hasEnumValues) {
                        return 0
                    }
                    const opts = root._entry.enumOptions
                    const draftNum = Number(root._entry.draftText)
                    for (let i = 0; i < opts.length; ++i) {
                        if (opts[i].value === draftNum) {
                            return i
                        }
                    }
                    return 0
                }
                onActivated: function(index) {
                    if (root._controller && root._entry) {
                        const opts = root._entry.enumOptions
                        if (index >= 0 && index < opts.length) {
                            root._controller.setDraftText(root.paramName, String(opts[index].value))
                        }
                    }
                }
            }

            QGCTextField {
                objectName: root.objectName !== "" ? root.objectName + "_input" : ""
                Layout.fillWidth: true
                Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 10
                text: root._entry ? root._entry.draftText : ""
                enabled: root._canEdit
                placeholderText: qsTr("Signed Int32")
                onTextEdited: {
                    if (root._controller && root._entry) {
                        root._controller.setDraftText(root.paramName, text)
                    }
                }
            }

            QGCButton {
                objectName: root.objectName !== "" ? root.objectName + "_applyButton" : ""
                text: qsTr("Apply")
                primary: true
                enabled: root._canEdit && root._entry.dirty && root._entry.draftValid
                onClicked: {
                    if (root._controller) {
                        root._controller.applyParameter(root.paramName)
                    }
                }
            }

            QGCButton {
                objectName: root.objectName !== "" ? root.objectName + "_revertButton" : ""
                text: qsTr("Revert")
                enabled: root._controller !== null &&
                         root._entry !== null &&
                         root._entry.dirty &&
                         !root._controller.writeInProgress
                onClicked: {
                    if (root._controller) {
                        root._controller.revertDraft(root.paramName)
                    }
                }
            }

            QGCButton {
                objectName: root.objectName !== "" ? root.objectName + "_retryButton" : ""
                text: qsTr("Retry")
                visible: root._entry !== null &&
                         (root._entry.writeState === VEGAParameterController.WriteState.WriteTimedOut ||
                          root._entry.writeState === VEGAParameterController.WriteState.ConnectionLost ||
                          root._entry.writeState === VEGAParameterController.WriteState.WriteRejected)
                enabled: root._controller !== null &&
                         root._entry !== null &&
                         root._entry.draftValid &&
                         !root._controller.writeInProgress
                onClicked: {
                    if (root._controller) {
                        root._controller.retryWrite(root.paramName)
                    }
                }
            }
        }

        QGCLabel {
            objectName: root.objectName !== "" ? root.objectName + "_statusLabel" : ""
            Layout.fillWidth: true
            visible: root._entry !== null && root._entry.statusMessage !== ""
            text: root._entry ? root._entry.statusMessage : ""
            color: {
                if (!root._entry) {
                    return VEGATheme.textSecondary
                }
                if (!root._entry.draftValid ||
                        root._entry.writeState === VEGAParameterController.WriteState.WriteRejected ||
                        root._entry.writeState === VEGAParameterController.WriteState.WriteTimedOut ||
                        root._entry.writeState === VEGAParameterController.WriteState.ConnectionLost) {
                    return VEGATheme.error
                }
                if (root._entry.writeState === VEGAParameterController.WriteState.WriteConfirmed) {
                    return VEGATheme.success
                }
                return VEGATheme.warning
            }
            font.pointSize: ScreenTools.smallFontPointSize
            wrapMode: Text.WordWrap
        }
    }
}
