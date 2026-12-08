#pragma once

#include <QtCore/QVariantList>
#include <QtQmlIntegration/QtQmlIntegration>

#include "AutoPilotPlugin.h"

class VEGACapabilityModel;
class VEGAParameterController;

/// AutoPilotPlugin for confirmed VEGA ARIES vehicles.
/// Exposes the centralized capability model, parameter lifecycle controller, and all VEGA sections.
class VEGAAutoPilotPlugin : public AutoPilotPlugin
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")
    Q_MOC_INCLUDE("VEGACapabilityModel.h")
    Q_MOC_INCLUDE("VEGAParameterController.h")

    Q_PROPERTY(VEGACapabilityModel* capabilities READ capabilities CONSTANT)
    Q_PROPERTY(VEGAParameterController* parameterController READ parameterController CONSTANT)

public:
    explicit VEGAAutoPilotPlugin(Vehicle* vehicle, QObject* parent = nullptr);
    ~VEGAAutoPilotPlugin() override;

    VEGACapabilityModel* capabilities() const { return _capabilities; }

    VEGAParameterController* parameterController() const { return _parameterController; }

    const QVariantList& vehicleComponents() final;
    QString prerequisiteSetup(VehicleComponent* component) const final;

private:
    VEGACapabilityModel* _capabilities = nullptr;
    VEGAParameterController* _parameterController = nullptr;
    QVariantList _components;
};
