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
    readonly property var telemetry: (autopilotPlugin && autopilotPlugin.telemetry) ? autopilotPlugin.telemetry : null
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
            id: "flightOps",
            label: qsTr("Flight Ops"),
            icon: "/qmlimages/FlightModesComponentIcon.png",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFlightOpsPage.qml"
        },
        {
            id: "intelligence",
            label: qsTr("Flight Intelligence"),
            icon: "/qmlimages/OnboardLogIcon.svg",
            source: "qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFlightIntelligencePage.qml"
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

    onTelemetryChanged: {
        if (pageLoader.item && ("telemetry" in pageLoader.item)) {
            pageLoader.item.telemetry = Qt.binding(function() { return root.telemetry })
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
        anchors.margins: ScreenTools.defaultFontPixelWidth * 0.5
        spacing: ScreenTools.defaultFontPixelWidth * 0.75

        // Stock QGC setup navigation rail.
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 20
            color: VEGATheme.bgSecondary
            border.width: 1
            border.color: VEGATheme.borderSubtle
            radius: 0

            QGCFlickable {
                objectName: "vegaConfig_navFlickable"
                anchors.fill: parent
                anchors.margins: ScreenTools.defaultFontPixelWidth * 0.35
                contentWidth: width
                contentHeight: navColumn.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                clip: true

                ColumnLayout {
                    id: navColumn
                    width: parent.width
                    spacing: ScreenTools.defaultFontPixelHeight * 0.1

                    Repeater {
                        model: root._navItems

                        Button {
                            id: navButton
                            objectName: "vegaConfig_nav_" + modelData.id
                            Layout.fillWidth: true
                            leftPadding: ScreenTools.defaultFontPixelWidth * 0.65
                            rightPadding: ScreenTools.defaultFontPixelWidth * 0.65
                            topPadding: ScreenTools.defaultFontPixelHeight * 0.45
                            bottomPadding: ScreenTools.defaultFontPixelHeight * 0.45
                            hoverEnabled: !ScreenTools.isMobile

                            required property var modelData

                            readonly property bool selected: root._selectedId === modelData.id

                            background: Rectangle {
                                color: navButton.selected
                                           ? VEGATheme.selection
                                           : (navButton.hovered ? VEGATheme.bgElevated : "transparent")
                                radius: 0
                            }

                            contentItem: RowLayout {
                                spacing: ScreenTools.defaultFontPixelWidth * 0.6

                                QGCColoredImage {
                                    Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 1.05
                                    Layout.preferredHeight: Layout.preferredWidth
                                    source: navButton.modelData.icon
                                    color: navButton.selected ? VEGATheme.selectionText : VEGATheme.textSecondary
                                    fillMode: Image.PreserveAspectFit
                                }

                                QGCLabel {
                                    Layout.fillWidth: true
                                    text: navButton.modelData.label
                                    color: navButton.selected ? VEGATheme.selectionText : VEGATheme.textPrimary
                                    font.pointSize: ScreenTools.defaultFontPointSize
                                    elide: Text.ElideRight
                                }
                            }

                            onClicked: root._selectPage(modelData.id, modelData.source)
                        }
                    }
                }
            }
        }

        // Page content area.
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: VEGATheme.bgPrimary
            radius: 0

            Loader {
                id: pageLoader
                objectName: "vegaConfig_pageLoader"
                anchors.fill: parent

                onLoaded: {
                    if (item) {
                        item.activeVehicle = Qt.binding(function() { return root.activeVehicle })
                        item.capabilities = Qt.binding(function() { return root.capabilities })
                        if ("telemetry" in item) {
                            item.telemetry = Qt.binding(function() { return root.telemetry })
                        }
                        if ("parameterController" in item) {
                            item.parameterController = Qt.binding(function() { return root.parameterController })
                        }
                    }
                }
            }
        }
    }
}
