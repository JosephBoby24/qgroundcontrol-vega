#pragma once

#include <QtCore/QUrl>

#include "VehicleComponent.h"

/// Parametric VehicleComponent representing a VEGA ARIES setup section.
class VEGAVehicleComponent : public VehicleComponent
{
    Q_OBJECT

public:
    enum class Section
    {
        Frame = 0,
        Radio,
        FlightModes,
        Sensors,
        Power,
        Motors,
        Safety,
        Tuning,
    };
    Q_ENUM(Section)

    VEGAVehicleComponent(Section section, Vehicle* vehicle, AutoPilotPlugin* autopilot, QObject* parent = nullptr);
    ~VEGAVehicleComponent() override = default;

    Section section() const { return _section; }

    QString name() const override { return _name; }

    QString description() const override { return _description; }

    QString iconResource() const override { return _iconResource; }

    bool requiresSetup() const override { return false; }

    int setupOrder() const override { return static_cast<int>(_section) + 1; }

    bool setupComplete() const override { return true; }

    QUrl setupSource() const override { return _setupSource; }

    QUrl summaryQmlSource() const override { return {}; }

    QStringList setupCompleteChangedTriggerList() const override { return {}; }

private:
    Section _section;
    QString _name;
    QString _description;
    QString _iconResource;
    QUrl _setupSource;
};
