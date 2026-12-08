import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QGroundControl
import QGroundControl.Controls

Rectangle {
    id: root
    objectName: "vegaConfig_root"
    color: VEGATheme.bgPrimary

    property var activeVehicle: null
    readonly property var autopilotPlugin: activeVehicle ? activeVehicle.autopilotPlugin : null
    readonly property var capabilities: (autopilotPlugin && autopilotPlugin.capabilities) ? autopilotPlugin.capabilities : null
    readonly property var parameterController: (autopilotPlugin && autopilotPlugin.parameterController) ? autopilotPlugin.parameterController : null

    property string _selectedId: "summary"

    readonly property var _navItems: [
        {
            id: "summary",
            label: qsTr("Summary"),
            icon: "/qmlimages/VehicleSummaryIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGASummaryPage.qml"
        },
        {
            id: "frame",
            label: qsTr("Frame"),
            icon: "/qmlimages/AirframeComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFramePage.qml"
        },
        {
            id: "radio",
            label: qsTr("Radio"),
            icon: "/qmlimages/RadioComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGARadioPage.qml"
        },
        {
            id: "flightModes",
            label: qsTr("Flight Modes"),
            icon: "/qmlimages/FlightModesComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFlightModesPage.qml"
        },
        {
            id: "sensors",
            label: qsTr("Sensors"),
            icon: "/qmlimages/SensorsComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGASensorsPage.qml"
        },
        {
            id: "power",
            label: qsTr("Power"),
            icon: "/qmlimages/PowerComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAPowerPage.qml"
        },
        {
            id: "motors",
            label: qsTr("Motors"),
            icon: "/qmlimages/MotorComponentIcon.svg",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAMotorsPage.qml"
        },
        {
            id: "safety",
            label: qsTr("Safety"),
            icon: "/qmlimages/SafetyComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGASafetyPage.qml"
        },
        {
            id: "tuning",
            label: qsTr("Tuning"),
            icon: "/qmlimages/TuningComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGATuningPage.qml"
        },
        {
            id: "parameters",
            label: qsTr("Parameters"),
            icon: "/qmlimages/subMenuButtonImage.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAParametersPage.qml"
        },
        {
            id: "firmware",
            label: qsTr("Firmware"),
            icon: "/qmlimages/FirmwareUpgradeIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFirmwarePage.qml"
        }
    ]

    function _stateForNavId(navId) {
        if (!capabilities) {
            return VEGACapabilityModel.Unknown
        }
        switch (navId) {
        case "summary":
            return capabilities.connectionState
        case "frame":
            return capabilities.frameParamState
        case "radio":
            return capabilities.rcState
        case "flightModes":
            return capabilities.flightModesState
        case "sensors":
            return capabilities.imuState
        case "power":
            return capabilities.batteryState
        case "motors":
            return capabilities.motorOutputState
        case "safety":
            return capabilities.armingState
        case "tuning":
            return capabilities.tuningState
        case "parameters":
            return capabilities.parametersState
        case "firmware":
            return capabilities.firmwareIdentityState
        default:
            return VEGACapabilityModel.Unknown
        }
    }

    function _selectPage(navId, sourceUrl) {
        if (typeof mainWindow !== "undefined" && typeof mainWindow.allowViewSwitch === "function") {
            if (!mainWindow.allowViewSwitch()) {
                return
            }
        }
        _selectedId = navId
        pageLoader.setSource(sourceUrl, {
            activeVehicle: root.activeVehicle,
            capabilities: root.capabilities
        })
    }

    onCapabilitiesChanged: {
        if (pageLoader.item) {
            pageLoader.item.activeVehicle = root.activeVehicle
            pageLoader.item.capabilities = root.capabilities
        }
    }

    onParameterControllerChanged: {
        if (pageLoader.item && ("parameterController" in pageLoader.item)) {
            pageLoader.item.parameterController = root.parameterController
        }
    }

    Component.onCompleted: {
        _selectPage("summary", _navItems[0].source)
    }

    DeadMouseArea {
        anchors.fill: parent
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.75
        spacing: ScreenTools.defaultFontPixelWidth * 1.25

        // Left navigation rail
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: Math.max(ScreenTools.defaultFontPixelWidth * 26, navColumn.implicitWidth + ScreenTools.defaultFontPixelWidth * 2)
            color: VEGATheme.bgSecondary
            border.width: 1
            border.color: VEGATheme.borderSubtle
            radius: ScreenTools.defaultBorderRadius * 1.5

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.85
                spacing: ScreenTools.defaultFontPixelHeight * 0.75

                // Typographic VEGA ARIES branding header
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: brandColumn.implicitHeight + ScreenTools.defaultFontPixelHeight
                    color: VEGATheme.bgElevated
                    border.width: 1
                    border.color: VEGATheme.borderAccent
                    radius: ScreenTools.defaultBorderRadius * 1.25

                    ColumnLayout {
                        id: brandColumn
                        anchors.fill: parent
                        anchors.margins: ScreenTools.defaultFontPixelHeight * 0.6
                        spacing: ScreenTools.defaultFontPixelHeight * 0.2

                        RowLayout {
                            Layout.fillWidth: true

                            QGCLabel {
                                text: qsTr("VEGA ARIES")
                                color: VEGATheme.accentCyan
                                font.pointSize: ScreenTools.mediumFontPointSize
                                font.bold: true
                                font.letterSpacing: 1.5
                            }

                            Item { Layout.fillWidth: true }

                            Rectangle {
                                width: ScreenTools.defaultFontPixelHeight * 0.55
                                height: width
                                radius: width / 2
                                color: root.capabilities ? VEGATheme.stateColor(root.capabilities.connectionState) : VEGATheme.muted
                            }
                        }

                        QGCLabel {
                            Layout.fillWidth: true
                            text: root.capabilities
                                      ? qsTr("%1 · v%2").arg(root.capabilities.firmwareIdentityString).arg(root.capabilities.firmwareVersionString)
                                      : qsTr("Flight Controller Setup")
                            color: VEGATheme.textSecondary
                            font.pointSize: ScreenTools.smallFontPointSize
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: VEGATheme.borderSubtle
                }

                QGCFlickable {
                    objectName: "vegaConfig_navFlickable"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentHeight: navColumn.implicitHeight
                    contentWidth: width
                    flickableDirection: Flickable.VerticalFlick
                    clip: true

                    ColumnLayout {
                        id: navColumn
                        width: parent.width
                        spacing: ScreenTools.defaultFontPixelHeight * 0.25

                        Repeater {
                            model: root._navItems

                            Button {
                                id: navButton
                                objectName: "vegaConfig_nav_" + modelData.id
                                Layout.fillWidth: true
                                leftPadding: ScreenTools.defaultFontPixelWidth * 0.85
                                rightPadding: ScreenTools.defaultFontPixelWidth * 0.85
                                topPadding: ScreenTools.defaultFontPixelHeight * 0.5
                                bottomPadding: ScreenTools.defaultFontPixelHeight * 0.5
                                hoverEnabled: !ScreenTools.isMobile

                                required property var modelData

                                readonly property bool selected: root._selectedId === modelData.id
                                readonly property int itemState: root._stateForNavId(modelData.id)

                                background: Rectangle {
                                    color: navButton.selected
                                               ? VEGATheme.accentSubtle
                                               : (navButton.hovered ? VEGATheme.bgElevated : "transparent")
                                    border.width: navButton.selected ? 1 : 0
                                    border.color: VEGATheme.accentCyan
                                    radius: ScreenTools.defaultBorderRadius
                                }

                                contentItem: RowLayout {
                                    spacing: ScreenTools.defaultFontPixelWidth * 0.75

                                    QGCColoredImage {
                                        Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 1.1
                                        Layout.preferredHeight: Layout.preferredWidth
                                        source: navButton.modelData.icon
                                        color: navButton.selected ? VEGATheme.accentCyan : VEGATheme.textSecondary
                                        fillMode: Image.PreserveAspectFit
                                    }

                                    QGCLabel {
                                        Layout.fillWidth: true
                                        text: navButton.modelData.label
                                        color: navButton.selected ? VEGATheme.textPrimary : VEGATheme.textSecondary
                                        font.pointSize: ScreenTools.defaultFontPointSize
                                        font.bold: navButton.selected
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        width: ScreenTools.defaultFontPixelHeight * 0.48
                                        height: width
                                        radius: width / 2
                                        color: VEGATheme.stateColor(navButton.itemState)
                                    }
                                }

                                onClicked: root._selectPage(modelData.id, modelData.source)
                            }
                        }
                    }
                }
            }
        }

        // Page content area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: VEGATheme.bgPrimary
            border.width: 1
            border.color: VEGATheme.borderSubtle
            radius: ScreenTools.defaultBorderRadius * 1.5

            Loader {
                id: pageLoader
                objectName: "vegaConfig_pageLoader"
                anchors.fill: parent
                anchors.margins: ScreenTools.defaultFontPixelHeight * 0.5

                onLoaded: {
                    if (item) {
                        item.activeVehicle = Qt.binding(function() { return root.activeVehicle })
                        item.capabilities = Qt.binding(function() { return root.capabilities })
                        if ("parameterController" in item) {
                            item.parameterController = Qt.binding(function() { return root.parameterController })
                        }
                    }
                }
            }
        }
    }
}
