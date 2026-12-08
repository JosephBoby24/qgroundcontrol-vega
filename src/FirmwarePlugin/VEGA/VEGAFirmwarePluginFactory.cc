#include "VEGAFirmwarePluginFactory.h"

#include "VEGAFirmwarePlugin.h"

VEGAFirmwarePluginFactory g_vegaFirmwarePluginFactory;

VEGAFirmwarePluginFactory::VEGAFirmwarePluginFactory() = default;

QList<QGCMAVLink::FirmwareClass_t> VEGAFirmwarePluginFactory::supportedFirmwareClasses() const
{
    // VEGA preserves MAV_AUTOPILOT_GENERIC rather than claiming a separate MAV_AUTOPILOT enum.
    return {};
}

FirmwarePlugin* VEGAFirmwarePluginFactory::firmwarePluginForAutopilot(MAV_AUTOPILOT autopilotType, MAV_TYPE vehicleType)
{
    Q_UNUSED(autopilotType);
    Q_UNUSED(vehicleType);
    return nullptr;
}

bool VEGAFirmwarePluginFactory::matchesVehicle(const Vehicle* vehicle) const
{
    return VEGAFirmwarePlugin::isVegaAriesVehicle(vehicle);
}

FirmwarePlugin* VEGAFirmwarePluginFactory::firmwarePluginForVehicle(const Vehicle* vehicle)
{
    if (!matchesVehicle(vehicle)) {
        return nullptr;
    }

    if (!_pluginInstance) {
        _pluginInstance = new VEGAFirmwarePlugin(this);
    }
    return _pluginInstance;
}
