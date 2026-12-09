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
        spacing: 0

        // Structured VEGA engineering setup navigation rail
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: ScreenTools.defaultFontPixelWidth * 23.5
            color: VEGATheme.bgSecondary
            radius: 0

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: railTitle.implicitHeight + ScreenTools.defaultFontPixelHeight * 0.9
                    color: VEGATheme.bgElevated

                    ColumnLayout {
                        id: railTitle
                        anchors.fill: parent
                        anchors.leftMargin: ScreenTools.defaultFontPixelWidth * 0.95
                        anchors.rightMargin: ScreenTools.defaultFontPixelWidth * 0.75
                        anchors.topMargin: ScreenTools.defaultFontPixelHeight * 0.45
                        anchors.bottomMargin: ScreenTools.defaultFontPixelHeight * 0.45
                        spacing: 0

                        QGCLabel {
                            Layout.fillWidth: true
                            text: qsTr("VEGA ARIES")
                            color: VEGATheme.textPrimary
                            font.pointSize: ScreenTools.smallFontPointSize
                            font.bold: true
                            font.letterSpacing: 0.6
                            elide: Text.ElideRight
                        }

                        QGCLabel {
                            Layout.fillWidth: true
                            text: qsTr("Vehicle Setup")
                            color: VEGATheme.muted
                            font.pointSize: ScreenTools.smallFontPointSize * 0.9
                            elide: Text.ElideRight
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: VEGATheme.borderDivider
                }

                QGCFlickable {
                    objectName: "vegaConfig_navFlickable"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: ScreenTools.defaultFontPixelWidth * 0.35
                    contentWidth: width
                    contentHeight: navColumn.implicitHeight
                    flickableDirection: Flickable.VerticalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    ColumnLayout {
                        id: navColumn
                        width: parent.width
                        spacing: ScreenTools.defaultFontPixelHeight * 0.14

                        Repeater {
                            model: root._navItems

                            Button {
                                id: navButton
                                objectName: "vegaConfig_nav_" + modelData.id
                                Layout.fillWidth: true
                                leftPadding: ScreenTools.defaultFontPixelWidth * 0.75
                                rightPadding: ScreenTools.defaultFontPixelWidth * 0.65
                                topPadding: ScreenTools.defaultFontPixelHeight * 0.46
                                bottomPadding: ScreenTools.defaultFontPixelHeight * 0.46
                                hoverEnabled: !ScreenTools.isMobile

                                required property var modelData

                                readonly property bool selected: root._selectedId === modelData.id

                                background: Rectangle {
                                    color: navButton.selected
                                               ? VEGATheme.selectionSubtle
                                               : (navButton.hovered ? VEGATheme.bgElevated : "transparent")
                                    border.width: navButton.selected ? 1 : 0
                                    border.color: VEGATheme.borderSubtle
                                    radius: 2

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: 3
                                        color: VEGATheme.accent
                                        visible: navButton.selected
                                    }
                                }

                                contentItem: RowLayout {
                                    spacing: ScreenTools.defaultFontPixelWidth * 0.65

                                    QGCColoredImage {
                                        Layout.preferredWidth: ScreenTools.defaultFontPixelHeight * 1.05
                                        Layout.preferredHeight: Layout.preferredWidth
                                        source: navButton.modelData.icon
                                        color: navButton.selected ? VEGATheme.accent : VEGATheme.textSecondary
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
                                }

                                onClicked: root._selectPage(modelData.id, modelData.source)
                            }
                        }
                    }
                }
            }
        }

        // Hairline divider separating navigation rail from content area
        Rectangle {
            Layout.fillHeight: true
            implicitWidth: 1
            color: VEGATheme.borderSubtle
        }

        // Page content area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: VEGATheme.bgPrimary
            radius: 0
            clip: true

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
