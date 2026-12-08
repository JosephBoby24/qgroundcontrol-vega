#pragma once

#include "FirmwarePluginFactory.h"

class VEGAFirmwarePlugin;

/// Factory registering VEGA ARIES plugin support without hijacking generic autopilots.
class VEGAFirmwarePluginFactory : public FirmwarePluginFactory
{
    Q_OBJECT

public:
    VEGAFirmwarePluginFactory();
    ~VEGAFirmwarePluginFactory() override = default;

    QList<QGCMAVLink::FirmwareClass_t> supportedFirmwareClasses() const final;
    FirmwarePlugin* firmwarePluginForAutopilot(MAV_AUTOPILOT autopilotType, MAV_TYPE vehicleType) final;
    bool matchesVehicle(const Vehicle* vehicle) const final;
    FirmwarePlugin* firmwarePluginForVehicle(const Vehicle* vehicle) final;

private:
    VEGAFirmwarePlugin* _pluginInstance = nullptr;
};
