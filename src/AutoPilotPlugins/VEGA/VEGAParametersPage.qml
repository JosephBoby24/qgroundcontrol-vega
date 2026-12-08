import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

Item {
    id: root
    objectName: "vegaParams_root"

    property var activeVehicle: null
    property var capabilities: null
    property var parameterController: null

    readonly property var _controller: parameterController
                                         ? parameterController
                                         : (activeVehicle && activeVehicle.autopilotPlugin
                                                ? activeVehicle.autopilotPlugin.parameterController
                                                : null)
    readonly property var _selectedEntry: _controller ? _controller.selectedEntry : null
    readonly property bool _hasController: _controller !== null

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

    function _bannerColor(severity) {
        switch (severity) {
        case VEGAParameterController.BannerSeverity.Success:
            return VEGATheme.success
        case VEGAParameterController.BannerSeverity.Warning:
            return VEGATheme.warning
        case VEGAParameterController.BannerSeverity.Error:
            return VEGATheme.error
        case VEGAParameterController.BannerSeverity.Info:
        default:
            return VEGATheme.accentCyan
        }
    }

    function _bannerBgColor(severity) {
        switch (severity) {
        case VEGAParameterController.BannerSeverity.Success:
            return VEGATheme.successSubtle
        case VEGAParameterController.BannerSeverity.Warning:
            return VEGATheme.warningSubtle
        case VEGAParameterController.BannerSeverity.Error:
            return VEGATheme.errorSubtle
        case VEGAParameterController.BannerSeverity.Info:
        default:
            return VEGATheme.accentSubtle
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.5
        spacing: ScreenTools.defaultFontPixelHeight * 0.7

        // Header + Refresh controls
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 1.4
            color: VEGATheme.bgSecondary
            border.width: 1
            border.color: VEGATheme.borderSubtle
            radius: ScreenTools.defaultBorderRadius * 1.5

            RowLayout {
                id: headerRow
                anchors.fill: parent
                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.75
                spacing: ScreenTools.defaultFontPixelWidth * 1.5

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: ScreenTools.defaultFontPixelHeight * 0.2

                    QGCLabel {
                        Layout.fillWidth: true
                        text: qsTr("VEGA ARIES Parameters")
                        color: VEGATheme.textPrimary
                        font.pointSize: ScreenTools.largeFontPointSize
                        font.bold: true
                    }

                    QGCLabel {
                        Layout.fillWidth: true
                        objectName: "vegaParams_readStatusLabel"
                        text: root._hasController ? root._controller.readStatusMessage : qsTr("Parameter controller unavailable.")
                        color: VEGATheme.textSecondary
                        font.pointSize: ScreenTools.defaultFontPointSize
                        wrapMode: Text.WordWrap
                    }
                }

                VEGAStatusBadge {
                    objectName: "vegaParams_readStateBadge"
                    capabilityState: {
                        if (!root._hasController) {
                            return VEGACapabilityModel.Unknown
                        }
                        switch (root._controller.readState) {
                        case VEGAParameterController.ReadState.Loaded:
                            return VEGACapabilityModel.Available
                        case VEGAParameterController.ReadState.PartialMissing:
                        case VEGAParameterController.ReadState.FailedTimeout:
                            return VEGACapabilityModel.NotYetVerified
                        case VEGAParameterController.ReadState.Disconnected:
                            return VEGACapabilityModel.NotDetected
                        default:
                            return VEGACapabilityModel.Unknown
                        }
                    }
                    labelOverride: root._hasController ? root._controller.readStateLabel : qsTr("Unavailable")
                }

                QGCButton {
                    objectName: "vegaParams_refreshButton"
                    text: (root._hasController &&
                           (root._controller.readState === VEGAParameterController.ReadState.FailedTimeout ||
                            root._controller.readState === VEGAParameterController.ReadState.PartialMissing))
                              ? qsTr("Retry Read")
                              : qsTr("Refresh")
                    enabled: root._hasController && !root._controller.writeInProgress
                    onClicked: {
                        if (root._controller) {
                            root._controller.refreshParameters()
                        }
                    }
                }
            }
        }

        // Permanent RAM-only truth banner
        VEGAPhaseNoticeBanner {
            objectName: "vegaParams_ramWarningBanner"
            Layout.fillWidth: true
            title: qsTr("RAM-Only Parameter Storage (Volatile)")
            message: qsTr("VEGA ARIES stores parameters in RAM only. Confirmed writes take effect immediately in active RAM but will NOT survive a board reboot. Non-volatile flash save is not implemented.")
            accentColor: VEGATheme.warning
            backgroundColor: VEGATheme.warningSubtle
        }

        // Dynamic operation status banner
        Rectangle {
            objectName: "vegaParams_statusBanner"
            Layout.fillWidth: true
            visible: root._hasController && root._controller.lastBannerMessage !== ""
            implicitHeight: statusBannerRow.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.9
            color: root._hasController ? root._bannerBgColor(root._controller.lastBannerSeverity) : VEGATheme.mutedSubtle
            border.width: 1
            border.color: root._hasController ? root._bannerColor(root._controller.lastBannerSeverity) : VEGATheme.borderSubtle
            radius: ScreenTools.defaultBorderRadius

            RowLayout {
                id: statusBannerRow
                anchors.fill: parent
                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.45
                spacing: ScreenTools.defaultFontPixelWidth

                QGCLabel {
                    objectName: "vegaParams_statusBannerText"
                    Layout.fillWidth: true
                    text: root._hasController ? root._controller.lastBannerMessage : ""
                    color: VEGATheme.textPrimary
                    font.pointSize: ScreenTools.defaultFontPointSize
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Search and Filter Controls
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: filterGrid.implicitHeight + ScreenTools.defaultFontPixelHeight
            color: VEGATheme.bgSecondary
            border.width: 1
            border.color: VEGATheme.borderSubtle
            radius: ScreenTools.defaultBorderRadius * 1.25

            RowLayout {
                id: filterGrid
                anchors.fill: parent
                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.5
                spacing: ScreenTools.defaultFontPixelWidth * 0.8

                QGCTextField {
                    id: searchField
                    objectName: "vegaParams_searchField"
                    Layout.fillWidth: true
                    Layout.minimumWidth: ScreenTools.defaultFontPixelWidth * 18
                    placeholderText: qsTr("Search name, description, or category...")
                    text: root._hasController ? root._controller.searchText : ""
                    onTextChanged: {
                        if (root._controller && root._controller.searchText !== text) {
                            root._controller.searchText = text
                        }
                    }
                }

                QGCComboBox {
                    id: categoryCombo
                    objectName: "vegaParams_categoryFilter"
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 18
                    model: root._hasController ? root._controller.availableCategories : [qsTr("All")]
                    currentIndex: {
                        if (!root._hasController) {
                            return 0
                        }
                        const idx = root._controller.availableCategories.indexOf(root._controller.categoryFilter)
                        return idx >= 0 ? idx : 0
                    }
                    onActivated: function(index) {
                        if (root._controller) {
                            root._controller.categoryFilter = textAt(index)
                        }
                    }
                }

                QGCComboBox {
                    id: typeCombo
                    objectName: "vegaParams_typeFilter"
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 11
                    model: root._hasController ? root._controller.availableTypes : [qsTr("All")]
                    currentIndex: {
                        if (!root._hasController) {
                            return 0
                        }
                        const idx = root._controller.availableTypes.indexOf(root._controller.typeFilter)
                        return idx >= 0 ? idx : 0
                    }
                    onActivated: function(index) {
                        if (root._controller) {
                            root._controller.typeFilter = textAt(index)
                        }
                    }
                }

                QGCComboBox {
                    id: editableCombo
                    objectName: "vegaParams_editableFilter"
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 13
                    model: ["All", "Writable", "Read-Only"]
                    currentIndex: root._hasController ? Math.max(0, model.indexOf(root._controller.editableFilter)) : 0
                    onActivated: function(index) {
                        if (root._controller) {
                            root._controller.editableFilter = textAt(index)
                        }
                    }
                }

                QGCComboBox {
                    id: stateCombo
                    objectName: "vegaParams_stateFilter"
                    Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 16
                    model: ["All", "Modified", "Pending / Failed", "Missing"]
                    currentIndex: root._hasController ? Math.max(0, model.indexOf(root._controller.stateFilter)) : 0
                    onActivated: function(index) {
                        if (root._controller) {
                            root._controller.stateFilter = textAt(index)
                        }
                    }
                }

                QGCButton {
                    objectName: "vegaParams_clearFiltersButton"
                    text: qsTr("Clear")
                    onClicked: {
                        if (root._controller) {
                            root._controller.clearFilters()
                        }
                    }
                }
            }
        }

        // Main Split Browser: Parameter List (left) + Detail & Editor (right)
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: ScreenTools.defaultFontPixelWidth * 1.1

            // Left: Parameter List
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: root.width * 0.54
                color: VEGATheme.bgSecondary
                border.width: 1
                border.color: VEGATheme.borderSubtle
                radius: ScreenTools.defaultBorderRadius * 1.25

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: ScreenTools.defaultFontPixelHeight * 0.6
                    spacing: ScreenTools.defaultFontPixelHeight * 0.5

                    RowLayout {
                        Layout.fillWidth: true

                        QGCLabel {
                            objectName: "vegaParams_countLabel"
                            Layout.fillWidth: true
                            text: root._hasController
                                      ? qsTr("Showing %1 of %2 parameters (%3 loaded from vehicle)")
                                            .arg(root._controller.parameterModel.count)
                                            .arg(root._controller.expectedCount)
                                            .arg(root._controller.loadedCount)
                                      : qsTr("No parameter model loaded")
                            color: VEGATheme.textSecondary
                            font.pointSize: ScreenTools.smallFontPointSize
                        }
                    }

                    ListView {
                        id: paramListView
                        objectName: "vegaParams_listView"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        cacheBuffer: 0
                        spacing: ScreenTools.defaultFontPixelHeight * 0.35
                        model: root._hasController ? root._controller.parameterModel : null

                        ScrollBar.vertical: ScrollBar {
                            policy: ScrollBar.AsNeeded
                        }

                        delegate: Rectangle {
                            id: rowDelegate
                            required property var entry
                            required property int index

                            readonly property bool isSelected: root._selectedEntry !== null &&
                                                             root._selectedEntry.name === entry.name

                            objectName: "vegaParams_row_" + entry.name
                            width: paramListView.width - ScreenTools.defaultFontPixelWidth * 0.8
                            height: Math.round(ScreenTools.defaultFontPixelHeight * 3.8)
                            color: rowDelegate.isSelected ? VEGATheme.accentSubtle : VEGATheme.bgElevated
                            border.width: 1
                            border.color: rowDelegate.isSelected ? VEGATheme.accentCyan : VEGATheme.borderSubtle
                            radius: ScreenTools.defaultBorderRadius

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    if (root._controller) {
                                        root._controller.selectParameter(rowDelegate.entry.name)
                                    }
                                }
                            }

                            RowLayout {
                                id: rowContent
                                anchors.fill: parent
                                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.45
                                spacing: ScreenTools.defaultFontPixelWidth

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: ScreenTools.defaultFontPixelHeight * 0.15

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: ScreenTools.defaultFontPixelWidth * 0.6

                                        QGCLabel {
                                            text: rowDelegate.entry.name
                                            color: rowDelegate.isSelected ? VEGATheme.accentCyan : VEGATheme.textPrimary
                                            font.pointSize: ScreenTools.defaultFontPointSize
                                            font.bold: true
                                        }

                                        QGCLabel {
                                            text: rowDelegate.entry.group + " · " + rowDelegate.entry.typeLabel
                                            color: VEGATheme.textSecondary
                                            font.pointSize: ScreenTools.smallFontPointSize
                                        }

                                        Rectangle {
                                            visible: rowDelegate.entry.readOnly
                                            color: VEGATheme.mutedSubtle
                                            border.width: 1
                                            border.color: VEGATheme.borderSubtle
                                            radius: ScreenTools.defaultBorderRadius * 0.8
                                            implicitWidth: roLabel.implicitWidth + ScreenTools.defaultFontPixelWidth
                                            implicitHeight: roLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.15

                                            QGCLabel {
                                                id: roLabel
                                                anchors.centerIn: parent
                                                text: qsTr("Read-Only")
                                                color: VEGATheme.textSecondary
                                                font.pointSize: ScreenTools.smallFontPointSize * 0.9
                                            }
                                        }

                                        Rectangle {
                                            visible: rowDelegate.entry.dirty ||
                                                     rowDelegate.entry.writeState !== VEGAParameterController.WriteState.Loaded
                                            color: VEGATheme.bgSecondary
                                            border.width: 1
                                            border.color: root._writeStateColor(rowDelegate.entry.writeState)
                                            radius: ScreenTools.defaultBorderRadius * 0.8
                                            implicitWidth: wsLabel.implicitWidth + ScreenTools.defaultFontPixelWidth
                                            implicitHeight: wsLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.15

                                            QGCLabel {
                                                id: wsLabel
                                                anchors.centerIn: parent
                                                text: rowDelegate.entry.writeStateLabel
                                                color: root._writeStateColor(rowDelegate.entry.writeState)
                                                font.pointSize: ScreenTools.smallFontPointSize * 0.9
                                            }
                                        }
                                    }

                                    QGCLabel {
                                        Layout.fillWidth: true
                                        text: rowDelegate.entry.shortDescription
                                        color: VEGATheme.textSecondary
                                        font.pointSize: ScreenTools.smallFontPointSize
                                        elide: Text.ElideRight
                                    }
                                }

                                QGCLabel {
                                    text: rowDelegate.entry.confirmedDisplayValue
                                    color: VEGATheme.textPrimary
                                    font.pointSize: ScreenTools.defaultFontPointSize
                                    font.bold: true
                                }
                            }
                        }
                    }

                    QGCLabel {
                        Layout.fillWidth: true
                        visible: root._hasController && root._controller.parameterModel.count === 0
                        text: qsTr("No parameters match the current search and filter criteria.")
                        color: VEGATheme.warning
                        font.pointSize: ScreenTools.defaultFontPointSize
                        horizontalAlignment: Text.AlignHCenter
                    }
                }
            }

            // Right: Detail & Editor Pane
            Rectangle {
                objectName: "vegaParams_detailPane"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: root.width * 0.46
                color: VEGATheme.bgSecondary
                border.width: 1
                border.color: VEGATheme.borderSubtle
                radius: ScreenTools.defaultBorderRadius * 1.25

                QGCFlickable {
                    objectName: "vegaParams_detailFlickable"
                    anchors.fill: parent
                    anchors.margins: ScreenTools.defaultFontPixelHeight * 0.75
                    contentWidth: width
                    contentHeight: detailColumn.implicitHeight + ScreenTools.defaultFontPixelHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    ColumnLayout {
                        id: detailColumn
                        width: parent.width
                        spacing: ScreenTools.defaultFontPixelHeight * 0.75
                        visible: root._selectedEntry !== null

                        RowLayout {
                            Layout.fillWidth: true

                            QGCLabel {
                                objectName: "vegaParams_detailName"
                                Layout.fillWidth: true
                                text: root._selectedEntry ? root._selectedEntry.name : ""
                                color: VEGATheme.accentCyan
                                font.pointSize: ScreenTools.largeFontPointSize
                                font.bold: true
                            }

                            Rectangle {
                                color: VEGATheme.bgElevated
                                border.width: 1
                                border.color: root._selectedEntry
                                                  ? root._writeStateColor(root._selectedEntry.writeState)
                                                  : VEGATheme.borderSubtle
                                radius: ScreenTools.defaultBorderRadius
                                implicitWidth: detailBadgeLabel.implicitWidth + ScreenTools.defaultFontPixelWidth * 1.4
                                implicitHeight: detailBadgeLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.3

                                QGCLabel {
                                    id: detailBadgeLabel
                                    objectName: "vegaParams_detailWriteState"
                                    anchors.centerIn: parent
                                    text: root._selectedEntry ? root._selectedEntry.writeStateLabel : ""
                                    color: root._selectedEntry
                                               ? root._writeStateColor(root._selectedEntry.writeState)
                                               : VEGATheme.textSecondary
                                    font.pointSize: ScreenTools.smallFontPointSize
                                    font.bold: true
                                }
                            }
                        }

                        QGCLabel {
                            objectName: "vegaParams_detailDescription"
                            Layout.fillWidth: true
                            text: root._selectedEntry ? root._selectedEntry.longDescription : ""
                            color: VEGATheme.textSecondary
                            font.pointSize: ScreenTools.defaultFontPointSize
                            wrapMode: Text.WordWrap
                        }

                        VEGAKeyValueRow {
                            label: qsTr("Confirmed Firmware RAM Value")
                            value: root._selectedEntry ? root._selectedEntry.confirmedDisplayValue : ""
                            detail: root._selectedEntry && !root._selectedEntry.presentOnVehicle
                                        ? qsTr("Not yet received from vehicle")
                                        : qsTr("Confirmed via MAVLink PARAM_VALUE")
                        }

                        VEGAKeyValueRow {
                            label: qsTr("Category / Firmware Index")
                            value: root._selectedEntry
                                       ? qsTr("%1 · #%2 · %3")
                                             .arg(root._selectedEntry.group)
                                             .arg(root._selectedEntry.index)
                                             .arg(root._selectedEntry.typeLabel)
                                       : ""
                        }

                        VEGAKeyValueRow {
                            label: qsTr("Valid Range / Default")
                            value: root._selectedEntry
                                       ? qsTr("[%1 .. %2] · Default: %3")
                                             .arg(root._selectedEntry.minValue)
                                             .arg(root._selectedEntry.maxValue)
                                             .arg(root._selectedEntry.defaultValue)
                                       : ""
                            detail: root._selectedEntry && root._selectedEntry.units !== ""
                                        ? qsTr("Units: %1 · Volatile RAM storage (resets on reboot)").arg(root._selectedEntry.units)
                                        : qsTr("Volatile RAM storage (resets on reboot)")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: VEGATheme.borderSubtle
                        }

                        QGCLabel {
                            Layout.fillWidth: true
                            text: root._selectedEntry && root._selectedEntry.readOnly
                                      ? qsTr("Read-Only Parameter (Firmware Constant / Telemetry Flag)")
                                      : qsTr("Edit Parameter Value (Integer · RAM Only)")
                            color: VEGATheme.textPrimary
                            font.pointSize: ScreenTools.defaultFontPointSize
                            font.bold: true
                        }

                        // Enum preset selector when discrete choices exist
                        QGCComboBox {
                            objectName: "vegaParams_enumCombo"
                            Layout.fillWidth: true
                            visible: root._selectedEntry !== null && root._selectedEntry.hasEnumValues
                            enabled: root._selectedEntry !== null &&
                                     !root._selectedEntry.readOnly &&
                                     root._selectedEntry.presentOnVehicle &&
                                     !(root._controller && root._controller.writeInProgress)
                            model: {
                                if (!root._selectedEntry || !root._selectedEntry.hasEnumValues) {
                                    return []
                                }
                                var items = []
                                var opts = root._selectedEntry.enumOptions
                                for (var i = 0; i < opts.length; ++i) {
                                    items.push(opts[i].label + " (" + opts[i].value + ")")
                                }
                                return items
                            }
                            currentIndex: {
                                if (!root._selectedEntry || !root._selectedEntry.hasEnumValues) {
                                    return 0
                                }
                                var opts = root._selectedEntry.enumOptions
                                var draftNum = Number(root._selectedEntry.draftText)
                                for (var i = 0; i < opts.length; ++i) {
                                    if (opts[i].value === draftNum) {
                                        return i
                                    }
                                }
                                return 0
                            }
                            onActivated: function(index) {
                                if (root._controller && root._selectedEntry) {
                                    var opts = root._selectedEntry.enumOptions
                                    if (index >= 0 && index < opts.length) {
                                        root._controller.setDraftText(root._selectedEntry.name, String(opts[index].value))
                                    }
                                }
                            }
                        }

                        // Signed Int32 draft input
                        QGCTextField {
                            id: draftField
                            objectName: "vegaParams_draftInput"
                            Layout.fillWidth: true
                            text: root._selectedEntry ? root._selectedEntry.draftText : ""
                            enabled: root._selectedEntry !== null &&
                                     !root._selectedEntry.readOnly &&
                                     root._selectedEntry.presentOnVehicle &&
                                     !(root._controller && root._controller.writeInProgress)
                            placeholderText: qsTr("Enter signed Int32 value")
                            onTextEdited: {
                                if (root._controller && root._selectedEntry) {
                                    root._controller.setDraftText(root._selectedEntry.name, text)
                                }
                            }
                        }

                        // Validation or Firmware Status Box
                        Rectangle {
                            objectName: "vegaParams_detailStatusBox"
                            Layout.fillWidth: true
                            visible: root._selectedEntry !== null && root._selectedEntry.statusMessage !== ""
                            implicitHeight: detailStatusLabel.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.7
                            color: VEGATheme.bgElevated
                            border.width: 1
                            border.color: root._selectedEntry
                                              ? (!root._selectedEntry.draftValid
                                                     ? VEGATheme.error
                                                     : root._writeStateColor(root._selectedEntry.writeState))
                                              : VEGATheme.borderSubtle
                            radius: ScreenTools.defaultBorderRadius

                            QGCLabel {
                                id: detailStatusLabel
                                objectName: "vegaParams_detailStatusLabel"
                                anchors.fill: parent
                                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.35
                                text: root._selectedEntry ? root._selectedEntry.statusMessage : ""
                                color: root._selectedEntry && !root._selectedEntry.draftValid
                                           ? VEGATheme.error
                                           : VEGATheme.textPrimary
                                font.pointSize: ScreenTools.smallFontPointSize
                                wrapMode: Text.WordWrap
                            }
                        }

                        // Action Buttons
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: ScreenTools.defaultFontPixelWidth

                            QGCButton {
                                objectName: "vegaParams_applyButton"
                                text: qsTr("Apply to RAM")
                                primary: true
                                enabled: root._controller !== null &&
                                         root._selectedEntry !== null &&
                                         !root._selectedEntry.readOnly &&
                                         root._selectedEntry.presentOnVehicle &&
                                         root._selectedEntry.dirty &&
                                         root._selectedEntry.draftValid &&
                                         !root._controller.writeInProgress
                                onClicked: {
                                    if (root._controller && root._selectedEntry) {
                                        root._controller.applyParameter(root._selectedEntry.name)
                                    }
                                }
                            }

                            QGCButton {
                                objectName: "vegaParams_revertButton"
                                text: qsTr("Revert")
                                enabled: root._controller !== null &&
                                         root._selectedEntry !== null &&
                                         root._selectedEntry.dirty &&
                                         !root._controller.writeInProgress
                                onClicked: {
                                    if (root._controller && root._selectedEntry) {
                                        root._controller.revertDraft(root._selectedEntry.name)
                                    }
                                }
                            }

                            QGCButton {
                                objectName: "vegaParams_retryButton"
                                text: qsTr("Retry")
                                visible: root._selectedEntry !== null &&
                                         (root._selectedEntry.writeState === VEGAParameterController.WriteState.WriteTimedOut ||
                                          root._selectedEntry.writeState === VEGAParameterController.WriteState.ConnectionLost ||
                                          root._selectedEntry.writeState === VEGAParameterController.WriteState.WriteRejected)
                                enabled: root._controller !== null &&
                                         root._selectedEntry !== null &&
                                         root._selectedEntry.draftValid &&
                                         !root._controller.writeInProgress
                                onClicked: {
                                    if (root._controller && root._selectedEntry) {
                                        root._controller.retryWrite(root._selectedEntry.name)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
