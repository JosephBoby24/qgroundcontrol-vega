#include "VEGAVehicleComponent.h"

namespace {

AutoPilotPlugin::KnownVehicleComponent mapKnownComponent(VEGAVehicleComponent::Section section)
{
    switch (section) {
        case VEGAVehicleComponent::Section::Radio:
            return AutoPilotPlugin::KnownRadioVehicleComponent;
        case VEGAVehicleComponent::Section::FlightModes:
            return AutoPilotPlugin::KnownFlightModesVehicleComponent;
        case VEGAVehicleComponent::Section::Sensors:
            return AutoPilotPlugin::KnownSensorsVehicleComponent;
        case VEGAVehicleComponent::Section::Power:
            return AutoPilotPlugin::KnownPowerVehicleComponent;
        case VEGAVehicleComponent::Section::Motors:
            return AutoPilotPlugin::KnownESCVehicleComponent;
        case VEGAVehicleComponent::Section::Safety:
            return AutoPilotPlugin::KnownSafetyVehicleComponent;
        case VEGAVehicleComponent::Section::Frame:
        case VEGAVehicleComponent::Section::Tuning:
            return AutoPilotPlugin::UnknownVehicleComponent;
    }
    return AutoPilotPlugin::UnknownVehicleComponent;
}

}  // namespace

VEGAVehicleComponent::VEGAVehicleComponent(Section section, Vehicle* vehicle, AutoPilotPlugin* autopilot,
                                           QObject* parent)
    : VehicleComponent(vehicle, autopilot, mapKnownComponent(section), parent)
    , _section(section)
{
    switch (_section) {
        case Section::Frame:
            _name = tr("Frame");
            _description = tr("Quadrotor frame configuration metadata");
            _iconResource = QStringLiteral("/qmlimages/AirframeComponentIcon.png");
            _setupSource =
                QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFramePage.qml"));
            break;
        case Section::Radio:
            _name = tr("Radio");
            _description = tr("RC receiver input capability and link status");
            _iconResource = QStringLiteral("/qmlimages/RadioComponentIcon.png");
            _setupSource =
                QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGARadioPage.qml"));
            break;
        case Section::FlightModes:
            _name = tr("Flight Modes");
            _description = tr("Flight mode reporting and command capability");
            _iconResource = QStringLiteral("/qmlimages/FlightModesComponentIcon.png");
            _setupSource = QUrl::fromUserInput(
                QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAFlightModesPage.qml"));
            break;
        case Section::Sensors:
            _name = tr("Sensors");
            _description = tr("IMU, barometer, GNSS, and magnetometer status");
            _iconResource = QStringLiteral("/qmlimages/SensorsComponentIcon.png");
            _setupSource = QUrl::fromUserInput(
                QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGASensorsPage.qml"));
            break;
        case Section::Power:
            _name = tr("Power");
            _description = tr("Battery voltage and power telemetry status");
            _iconResource = QStringLiteral("/qmlimages/PowerComponentIcon.png");
            _setupSource =
                QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAPowerPage.qml"));
            break;
        case Section::Motors:
            _name = tr("Motors");
            _description = tr("Motor output and ESC actuator capability");
            _iconResource = QStringLiteral("/qmlimages/MotorComponentIcon.svg");
            _setupSource =
                QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGAMotorsPage.qml"));
            break;
        case Section::Safety:
            _name = tr("Safety");
            _description = tr("Arming policy and pre-arm safety status");
            _iconResource = QStringLiteral("/qmlimages/SafetyComponentIcon.png");
            _setupSource =
                QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGASafetyPage.qml"));
            break;
        case Section::Tuning:
            _name = tr("Tuning");
            _description = tr("Controller tuning and parameter exposure status");
            _iconResource = QStringLiteral("/qmlimages/TuningComponentIcon.png");
            _setupSource =
                QUrl::fromUserInput(QStringLiteral("qrc:/qml/QGroundControl/AutoPilotPlugins/VEGA/VEGATuningPage.qml"));
            break;
    }
}
