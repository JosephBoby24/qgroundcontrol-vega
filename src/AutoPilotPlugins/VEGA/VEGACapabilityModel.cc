#include "VEGACapabilityModel.h"

#include <QtCore/QtNumeric>

#include "BatteryFactGroupListModel.h"
#include "Fact.h"
#include "FirmwarePlugin.h"
#include "LinkInterface.h"
#include "MAVLinkLib.h"
#include "MAVLinkProtocol.h"
#include "ParameterManager.h"
#include "QGCLoggingCategory.h"
#include "QmlObjectListModel.h"
#include "VEGAFirmwarePlugin.h"
#include "Vehicle.h"
#include "VehicleGPSFactGroup.h"
#include "VehicleLinkManager.h"

QGC_LOGGING_CATEGORY(VEGACapabilityModelLog, "AutoPilotPlugins.VEGA.VEGACapabilityModel")

namespace {

bool isWatchedVegaParam(const QString& name)
{
    return name == QLatin1String("FRAME_CLASS") || name == QLatin1String("FRAME_TYPE") ||
           name == QLatin1String("MAG_SUPPORTED") || name == QLatin1String("CAL_VOLATILE") ||
           name == QLatin1String("CAL_SCHEMA") || name == QLatin1String("RC_ENABLE");
}

QString gnssFixTypeToString(int fixType)
{
    switch (fixType) {
        case 0:
            return QStringLiteral("No GPS");
        case 1:
            return QStringLiteral("No Fix");
        case 2:
            return QStringLiteral("2D Fix");
        case 3:
            return QStringLiteral("3D Fix");
        case 4:
            return QStringLiteral("DGPS");
        case 5:
            return QStringLiteral("RTK Float");
        case 6:
            return QStringLiteral("RTK Fixed");
        default:
            return QStringLiteral("Unknown");
    }
}

}  // namespace

VEGACapabilityModel::VEGACapabilityModel(Vehicle* vehicle, QObject* parent)
    : QObject(parent)
    , _vehicle(vehicle)
{
    if (!_vehicle) {
        qCWarning(VEGACapabilityModelLog) << "Constructed with null Vehicle";
        return;
    }

    _connectVehicleSignals();
    _connectPrimaryBattery();
    _evaluate();
}

VEGACapabilityModel::~VEGACapabilityModel() = default;

QString VEGACapabilityModel::stateLabel(CapabilityState state)
{
    switch (state) {
        case CapabilityState::Available:
            return tr("Available");
        case CapabilityState::Connected:
            return tr("Connected");
        case CapabilityState::Supported:
            return tr("Supported");
        case CapabilityState::Unsupported:
            return tr("Unsupported");
        case CapabilityState::NotDetected:
            return tr("Not detected");
        case CapabilityState::Unknown:
            return tr("Unknown");
        case CapabilityState::NotYetVerified:
            return tr("Not yet verified");
    }
    return tr("Unknown");
}

QString VEGACapabilityModel::autopilotTypeLabel() const
{
    return tr("Generic MAVLink (MAV_AUTOPILOT_GENERIC)");
}

QString VEGACapabilityModel::vehicleTypeLabel() const
{
    return tr("Quadrotor (MAV_TYPE_QUADROTOR)");
}

void VEGACapabilityModel::refresh()
{
    _evaluate();
}

void VEGACapabilityModel::_connectVehicleSignals()
{
    connect(_vehicle, &Vehicle::initialConnectComplete, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::gitHashChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::firmwareVersionChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::capabilityBitsChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::capabilitiesKnownChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::sensorsPresentBitsChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::sensorsEnabledBitsChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::sensorsHealthBitsChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::sensorsUnhealthyBitsChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::readyToFlyAvailableChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::readyToFlyChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::armedChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::flightModeChanged, this, &VEGACapabilityModel::_evaluate);
    connect(_vehicle, &Vehicle::rcChannelsRawChanged, this, &VEGACapabilityModel::_onRcChannelsRawChanged);

    if (VehicleLinkManager* const linkMgr = _vehicle->vehicleLinkManager()) {
        connect(linkMgr, &VehicleLinkManager::communicationLostChanged, this, &VEGACapabilityModel::_evaluate);
        connect(linkMgr, &VehicleLinkManager::primaryLinkChanged, this, &VEGACapabilityModel::_evaluate);
    }

    if (ParameterManager* const paramMgr = _vehicle->parameterManager()) {
        connect(paramMgr, &ParameterManager::parametersReadyChanged, this, [this](bool) {
            _connectWatchedParameter(QStringLiteral("FRAME_CLASS"));
            _connectWatchedParameter(QStringLiteral("FRAME_TYPE"));
            _connectWatchedParameter(QStringLiteral("MAG_SUPPORTED"));
            _connectWatchedParameter(QStringLiteral("CAL_VOLATILE"));
            _connectWatchedParameter(QStringLiteral("CAL_SCHEMA"));
            _connectWatchedParameter(QStringLiteral("RC_ENABLE"));
            _evaluate();
        });
        connect(paramMgr, &ParameterManager::missingParametersChanged, this, &VEGACapabilityModel::_evaluate);
        connect(paramMgr, &ParameterManager::parameterDownloadSkippedChanged, this, &VEGACapabilityModel::_evaluate);
        connect(paramMgr, &ParameterManager::factAdded, this, &VEGACapabilityModel::_onFactAdded);

        _connectWatchedParameter(QStringLiteral("FRAME_CLASS"));
        _connectWatchedParameter(QStringLiteral("FRAME_TYPE"));
        _connectWatchedParameter(QStringLiteral("MAG_SUPPORTED"));
        _connectWatchedParameter(QStringLiteral("CAL_VOLATILE"));
        _connectWatchedParameter(QStringLiteral("CAL_SCHEMA"));
        _connectWatchedParameter(QStringLiteral("RC_ENABLE"));
    }

    if (VehicleGPSFactGroup* const gps = _vehicle->gpsFactGroup()) {
        if (Fact* const lockFact = gps->lock()) {
            connect(lockFact, &Fact::rawValueChanged, this, &VEGACapabilityModel::_evaluate);
        }
        if (Fact* const countFact = gps->count()) {
            connect(countFact, &Fact::rawValueChanged, this, &VEGACapabilityModel::_evaluate);
        }
    }

    if (QmlObjectListModel* const batteries = _vehicle->batteries()) {
        connect(batteries, &QmlObjectListModel::countChanged, this, &VEGACapabilityModel::_onBatteriesChanged);
    }

    connect(MAVLinkProtocol::instance(), &MAVLinkProtocol::messageReceived, this,
            &VEGACapabilityModel::_onMavlinkMessageReceived);
}

void VEGACapabilityModel::_connectWatchedParameter(const QString& name)
{
    if (!_vehicle) {
        return;
    }

    ParameterManager* const paramMgr = _vehicle->parameterManager();
    if (!paramMgr || !paramMgr->parameterExists(ParameterManager::defaultComponentId, name)) {
        return;
    }

    Fact* const fact = paramMgr->getParameter(ParameterManager::defaultComponentId, name);
    _recordWatchedFact(fact, !_confirmedWatchedParams.contains(name) && !paramMgr->pendingWrites());
}

void VEGACapabilityModel::_recordWatchedFact(Fact* fact, bool updateConfirmed)
{
    if (!fact || !isWatchedVegaParam(fact->name())) {
        return;
    }

    if (updateConfirmed) {
        _confirmedWatchedParams.insert(fact->name(), fact->rawValue());
    }

    connect(fact, &Fact::vehicleUpdated, this, &VEGACapabilityModel::_onWatchedFactVehicleUpdated,
            Qt::UniqueConnection);
}

void VEGACapabilityModel::_onWatchedFactVehicleUpdated(const QVariant& confirmedValue)
{
    auto* const fact = qobject_cast<Fact*>(sender());
    if (!fact || !isWatchedVegaParam(fact->name())) {
        return;
    }

    _confirmedWatchedParams.insert(fact->name(), confirmedValue);
    _evaluate();
}

bool VEGACapabilityModel::_hasConfirmedParam(const QString& name) const
{
    return _confirmedWatchedParams.contains(name);
}

int VEGACapabilityModel::_confirmedParamInt(const QString& name, int fallback) const
{
    const auto it = _confirmedWatchedParams.constFind(name);
    if (it == _confirmedWatchedParams.constEnd() || !it->isValid()) {
        return fallback;
    }
    return it->toInt();
}

void VEGACapabilityModel::_connectPrimaryBattery()
{
    if (!_vehicle) {
        return;
    }

    QmlObjectListModel* const batteries = _vehicle->batteries();
    if (!batteries || batteries->count() == 0) {
        return;
    }

    BatteryFactGroup* const primaryBattery = qobject_cast<BatteryFactGroup*>(batteries->get(0));
    if (!primaryBattery || primaryBattery == _watchedBattery) {
        return;
    }

    _watchedBattery = primaryBattery;
    connect(primaryBattery->voltage(), &Fact::rawValueChanged, this, &VEGACapabilityModel::_evaluate,
            Qt::UniqueConnection);
    connect(primaryBattery->current(), &Fact::rawValueChanged, this, &VEGACapabilityModel::_evaluate,
            Qt::UniqueConnection);
    connect(primaryBattery->percentRemaining(), &Fact::rawValueChanged, this, &VEGACapabilityModel::_evaluate,
            Qt::UniqueConnection);
}

void VEGACapabilityModel::_onBatteriesChanged()
{
    _connectPrimaryBattery();
    _evaluate();
}

void VEGACapabilityModel::_onFactAdded(int componentId, Fact* fact)
{
    Q_UNUSED(componentId);
    if (!fact || !isWatchedVegaParam(fact->name())) {
        return;
    }

    ParameterManager* const paramMgr = _vehicle ? _vehicle->parameterManager() : nullptr;
    _recordWatchedFact(fact,
                       !_confirmedWatchedParams.contains(fact->name()) && (!paramMgr || !paramMgr->pendingWrites()));
    _evaluate();
}

void VEGACapabilityModel::_onRcChannelsRawChanged(const QVector<int>& channelValues)
{
    _rcChannelsReceived = true;
    _lastRcChannelCount = channelValues.size();
    _evaluate();
}

void VEGACapabilityModel::_onMavlinkMessageReceived(LinkInterface* link, const mavlink_message_t& message)
{
    Q_UNUSED(link);
    if (!_vehicle) {
        return;
    }

    if (message.sysid != _vehicle->id() || message.compid != _vehicle->defaultComponentId()) {
        return;
    }

    if (message.msgid == MAVLINK_MSG_ID_SYS_STATUS) {
        if (!_sysStatusReceived) {
            _sysStatusReceived = true;
            _evaluate();
        }
    } else if (message.msgid == MAVLINK_MSG_ID_RC_CHANNELS || message.msgid == MAVLINK_MSG_ID_RC_CHANNELS_RAW) {
        if (!_rcChannelsReceived) {
            _rcChannelsReceived = true;
            _evaluate();
        }
    }
}

void VEGACapabilityModel::_evaluate()
{
    if (!_vehicle) {
        return;
    }

    // Snapshot previous values so we only emit capabilitiesChanged() when something actually changed
    const auto oldTuple = std::tie(
        _connectionState, _connectionDetail, _firmwareIdentityState, _firmwareIdentityString, _firmwareVersionString,
        _mavlinkCapabilitiesSummary, _parametersState, _parametersDetail, _parameterCount, _parametersVolatile,
        _frameParamState, _frameOperationalState, _frameClassValue, _frameClassLabel, _frameTypeValue, _frameTypeLabel,
        _frameDetail, _imuState, _imuDetail, _baroState, _baroDetail, _gnssState, _gnssDetail, _gnssFixLabel,
        _gnssSatelliteCount, _magState, _magDetail, _batteryState, _batteryDetail, _batteryVoltageKnown,
        _batteryVoltageV, _batteryCurrentKnown, _batteryPercentKnown, _rcState, _rcDetail, _rcChannelCount,
        _flightModesState, _flightModesDetail, _currentFlightModeLabel, _motorOutputState, _motorOutputDetail,
        _armingState, _armingDetail, _missionState, _missionDetail, _tuningState, _tuningDetail);
    const auto prevSnapshot = oldTuple;

    // 1. Link & Connection
    VehicleLinkManager* const linkMgr = _vehicle->vehicleLinkManager();
    const bool hasLink = linkMgr && !linkMgr->primaryLink().expired();
    const bool commLost = linkMgr && linkMgr->communicationLost();
    if (hasLink && !commLost) {
        _connectionState = CapabilityState::Connected;
        _connectionDetail = tr("MAVLink link active (%1 messages received)").arg(_vehicle->messagesReceived());
    } else if (commLost) {
        _connectionState = CapabilityState::NotDetected;
        _connectionDetail = tr("Communication lost on primary MAVLink link");
    } else {
        _connectionState = CapabilityState::NotDetected;
        _connectionDetail = tr("No active MAVLink link");
    }

    // 2. Firmware Identity & Version
    const QString customVersion = _vehicle->gitHash().trimmed();
    const bool identityConfirmed = VEGAFirmwarePlugin::isVegaCustomVersion(customVersion);
    if (identityConfirmed) {
        _firmwareIdentityState = CapabilityState::Available;
        _firmwareIdentityString = customVersion;
    } else {
        _firmwareIdentityState = CapabilityState::Unknown;
        _firmwareIdentityString = tr("Unknown");
    }

    if (_vehicle->firmwareMajorVersion() != Vehicle::versionNotSetValue) {
        _firmwareVersionString = QStringLiteral("%1.%2.%3")
                                     .arg(_vehicle->firmwareMajorVersion())
                                     .arg(_vehicle->firmwareMinorVersion())
                                     .arg(_vehicle->firmwarePatchVersion());
    } else {
        _firmwareVersionString = tr("Unknown");
    }

    if (_vehicle->capabilitiesKnown()) {
        const uint64_t caps = _vehicle->capabilityBits();
        QStringList capNames;
        if (caps & MAV_PROTOCOL_CAPABILITY_MAVLINK2) {
            capNames << QStringLiteral("MAVLink 2");
        }
        if (caps & MAV_PROTOCOL_CAPABILITY_PARAM_FLOAT) {
            capNames << QStringLiteral("PARAM_FLOAT");
        }
        if (caps & MAV_PROTOCOL_CAPABILITY_COMMAND_INT) {
            capNames << QStringLiteral("COMMAND_INT");
        }
        if (caps & MAV_PROTOCOL_CAPABILITY_MISSION_INT) {
            capNames << QStringLiteral("MISSION_INT");
        }
        if (caps & MAV_PROTOCOL_CAPABILITY_SET_ATTITUDE_TARGET) {
            capNames << QStringLiteral("SET_ATTITUDE_TARGET");
        }
        _mavlinkCapabilitiesSummary = capNames.isEmpty() ? tr("None advertised") : capNames.join(QStringLiteral(", "));
    } else {
        _mavlinkCapabilitiesSummary = tr("Awaiting AUTOPILOT_VERSION");
    }

    // 3. Parameters & Frame Configuration
    ParameterManager* const paramMgr = _vehicle->parameterManager();
    const bool paramsReady = paramMgr && paramMgr->parametersReady() && !paramMgr->missingParameters();
    _parameterCount = paramMgr ? paramMgr->parameterNames(ParameterManager::defaultComponentId).count() : 0;

    if (_hasConfirmedParam(QStringLiteral("CAL_VOLATILE"))) {
        _parametersVolatile = (_confirmedParamInt(QStringLiteral("CAL_VOLATILE"), 1) != 0);
    } else if (paramMgr &&
               paramMgr->parameterExists(ParameterManager::defaultComponentId, QStringLiteral("CAL_VOLATILE"))) {
        Fact* const volatileFact =
            paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("CAL_VOLATILE"));
        _parametersVolatile = volatileFact ? (volatileFact->rawValue().toInt() != 0) : true;
    } else {
        _parametersVolatile = true;
    }

    if (paramsReady) {
        _parametersState = CapabilityState::Available;
        _parametersDetail = _parametersVolatile
                                ? tr("%1 parameters loaded (RAM-only, resets on reboot)").arg(_parameterCount)
                                : tr("%1 parameters loaded").arg(_parameterCount);
    } else if (paramMgr && paramMgr->parameterDownloadSkipped()) {
        _parametersState = CapabilityState::Unknown;
        _parametersDetail = tr("Parameter download skipped while vehicle reported armed");
    } else if (paramMgr && paramMgr->missingParameters()) {
        _parametersState = CapabilityState::NotYetVerified;
        _parametersDetail = tr("Partial parameter set (%1 received; missing parameters reported)").arg(_parameterCount);
    } else {
        _parametersState = CapabilityState::Unknown;
        _parametersDetail = tr("Downloading parameters from vehicle");
    }

    const bool hasFrameClass =
        paramMgr && paramMgr->parameterExists(ParameterManager::defaultComponentId, QStringLiteral("FRAME_CLASS"));
    const bool hasFrameType =
        paramMgr && paramMgr->parameterExists(ParameterManager::defaultComponentId, QStringLiteral("FRAME_TYPE"));
    if (paramsReady && hasFrameClass && hasFrameType) {
        if (!_hasConfirmedParam(QStringLiteral("FRAME_CLASS"))) {
            Fact* const classFact =
                paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("FRAME_CLASS"));
            if (classFact) {
                _confirmedWatchedParams.insert(QStringLiteral("FRAME_CLASS"), classFact->rawValue());
            }
        }
        if (!_hasConfirmedParam(QStringLiteral("FRAME_TYPE"))) {
            Fact* const typeFact =
                paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("FRAME_TYPE"));
            if (typeFact) {
                _confirmedWatchedParams.insert(QStringLiteral("FRAME_TYPE"), typeFact->rawValue());
            }
        }
        _frameClassValue = _confirmedParamInt(QStringLiteral("FRAME_CLASS"), -1);
        _frameTypeValue = _confirmedParamInt(QStringLiteral("FRAME_TYPE"), -1);

        _frameClassLabel = (_frameClassValue == 1) ? tr("Quad (1)") : tr("Unknown (%1)").arg(_frameClassValue);
        if (_frameTypeValue == 0) {
            _frameTypeLabel = tr("Plus (0)");
        } else if (_frameTypeValue == 1) {
            _frameTypeLabel = tr("X (1)");
        } else {
            _frameTypeLabel = tr("Unknown (%1)").arg(_frameTypeValue);
        }

        _frameParamState = CapabilityState::Available;
        _frameOperationalState = CapabilityState::NotYetVerified;
        _frameDetail = tr("Parameter-level RAM configuration confirmed; not operational flight/mixer capability");
    } else {
        _frameParamState = CapabilityState::Unknown;
        _frameOperationalState = CapabilityState::Unknown;
        _frameClassValue = -1;
        _frameTypeValue = -1;
        _frameClassLabel = tr("Unknown");
        _frameTypeLabel = tr("Unknown");
        _frameDetail = tr("Waiting for FRAME_CLASS and FRAME_TYPE parameters");
    }

    // 4. Sensors (from SYS_STATUS bitmasks + VehicleGPSFactGroup + MAG_SUPPORTED)
    const uint32_t presentBits = static_cast<uint32_t>(_vehicle->sensorsPresentBits());
    const uint32_t enabledBits = static_cast<uint32_t>(_vehicle->sensorsEnabledBits());
    const uint32_t unhealthyBits = static_cast<uint32_t>(_vehicle->sensorsUnhealthyBits());
    const bool haveSysStatus = _sysStatusReceived || (presentBits != 0U) || (enabledBits != 0U);

    if (!haveSysStatus) {
        _imuState = CapabilityState::Unknown;
        _imuDetail = tr("Awaiting SYS_STATUS sensor bitmask");
        _baroState = CapabilityState::Unknown;
        _baroDetail = tr("Awaiting SYS_STATUS sensor bitmask");
    } else {
        const uint32_t imuMask = MAV_SYS_STATUS_SENSOR_3D_GYRO | MAV_SYS_STATUS_SENSOR_3D_ACCEL;
        if (presentBits & imuMask) {
            if ((unhealthyBits & imuMask) == 0U) {
                _imuState = CapabilityState::Available;
                _imuDetail = tr("3D gyro and 3D accelerometer present and reporting valid samples");
            } else {
                _imuState = CapabilityState::NotDetected;
                _imuDetail = tr("IMU initialized but currently reporting unhealthy / no valid samples");
            }
        } else {
            _imuState = CapabilityState::NotDetected;
            _imuDetail = tr("IMU not detected in SYS_STATUS");
        }

        const uint32_t baroMask = MAV_SYS_STATUS_SENSOR_ABSOLUTE_PRESSURE;
        if (presentBits & baroMask) {
            if ((unhealthyBits & baroMask) == 0U) {
                _baroState = CapabilityState::Available;
                _baroDetail = tr("Barometer present and reporting pressure/altitude samples");
            } else {
                _baroState = CapabilityState::NotDetected;
                _baroDetail = tr("Barometer detected but currently reporting unhealthy samples");
            }
        } else {
            _baroState = CapabilityState::NotDetected;
            _baroDetail = tr("Barometer not detected in SYS_STATUS");
        }
    }

    // GNSS status
    VehicleGPSFactGroup* const gps = _vehicle->gpsFactGroup();
    const int gpsFix = (gps && gps->lock()) ? gps->lock()->rawValue().toInt() : 0;
    const int gpsSats = (gps && gps->count()) ? gps->count()->rawValue().toInt() : -1;
    _gnssFixLabel = gnssFixTypeToString(gpsFix);
    _gnssSatelliteCount = (gpsSats >= 0 && gpsSats < 255) ? gpsSats : -1;

    if (!haveSysStatus) {
        _gnssState = CapabilityState::Unknown;
        _gnssDetail = tr("Awaiting SYS_STATUS and GPS_RAW_INT");
    } else if (presentBits & MAV_SYS_STATUS_SENSOR_GPS) {
        if (unhealthyBits & MAV_SYS_STATUS_SENSOR_GPS) {
            _gnssState = CapabilityState::NotDetected;
            _gnssDetail = tr("GNSS receiver previously seen but NMEA stream timed out");
        } else if (gpsFix >= 2) {
            _gnssState = CapabilityState::Available;
            _gnssDetail =
                tr("%1 (%2 satellites)").arg(_gnssFixLabel).arg(_gnssSatelliteCount >= 0 ? _gnssSatelliteCount : 0);
        } else {
            _gnssState = CapabilityState::Connected;
            _gnssDetail = tr("GNSS receiver detected on UART; awaiting position fix (%1)").arg(_gnssFixLabel);
        }
    } else {
        _gnssState = CapabilityState::NotDetected;
        _gnssDetail = tr("No GNSS receiver detected on UART (normal if no receiver is attached)");
    }

    // Magnetometer status
    bool magParamUnsupported = false;
    if (_hasConfirmedParam(QStringLiteral("MAG_SUPPORTED"))) {
        magParamUnsupported = (_confirmedParamInt(QStringLiteral("MAG_SUPPORTED"), 1) == 0);
    } else if (paramMgr &&
               paramMgr->parameterExists(ParameterManager::defaultComponentId, QStringLiteral("MAG_SUPPORTED"))) {
        Fact* const magFact =
            paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("MAG_SUPPORTED"));
        magParamUnsupported = magFact && (magFact->rawValue().toInt() == 0);
    }

    if (haveSysStatus && (presentBits & MAV_SYS_STATUS_SENSOR_3D_MAG)) {
        if ((unhealthyBits & MAV_SYS_STATUS_SENSOR_3D_MAG) == 0U) {
            _magState = CapabilityState::Available;
            _magDetail = tr("3D magnetometer present and healthy");
        } else {
            _magState = CapabilityState::NotDetected;
            _magDetail = tr("3D magnetometer present but reporting unhealthy");
        }
    } else if (magParamUnsupported) {
        _magState = CapabilityState::Unsupported;
        _magDetail = tr("Magnetometer is not integrated in current firmware (MAG_SUPPORTED = 0)");
    } else if (haveSysStatus) {
        _magState = CapabilityState::NotDetected;
        _magDetail = tr("No magnetometer reported in SYS_STATUS");
    } else {
        _magState = CapabilityState::Unknown;
        _magDetail = tr("Awaiting SYS_STATUS and MAG_SUPPORTED parameter");
    }

    // 5. Power / Battery Telemetry
    _connectPrimaryBattery();
    _batteryVoltageKnown = false;
    _batteryVoltageV = 0.0;
    _batteryCurrentKnown = false;
    _batteryPercentKnown = false;

    if (_watchedBattery) {
        const double v = _watchedBattery->voltage() ? _watchedBattery->voltage()->rawValue().toDouble() : qQNaN();
        const double c = _watchedBattery->current() ? _watchedBattery->current()->rawValue().toDouble() : qQNaN();
        const double pct =
            _watchedBattery->percentRemaining() ? _watchedBattery->percentRemaining()->rawValue().toDouble() : qQNaN();
        if (qIsFinite(v) && v > 0.0) {
            _batteryVoltageKnown = true;
            _batteryVoltageV = v;
        }
        _batteryCurrentKnown = qIsFinite(c) && c >= 0.0;
        _batteryPercentKnown = qIsFinite(pct) && pct >= 0.0;
    }

    if (_batteryVoltageKnown) {
        _batteryState = CapabilityState::Available;
        _batteryDetail = _batteryCurrentKnown
                             ? tr("Measured battery voltage and current available")
                             : tr("Measured battery voltage available; current and SoC telemetry unsupported");
    } else if (haveSysStatus) {
        _batteryState = CapabilityState::NotDetected;
        _batteryDetail = tr("No credible battery voltage telemetry reported (SYS_STATUS voltage invalid)");
    } else {
        _batteryState = CapabilityState::Unknown;
        _batteryDetail = tr("Awaiting SYS_STATUS battery telemetry");
    }

    // 6. RC Input
    _rcChannelCount = _lastRcChannelCount;
    if (_rcChannelCount > 0) {
        _rcState = CapabilityState::Connected;
        _rcDetail = tr("%1 RC channels active").arg(_rcChannelCount);
    } else if (_rcChannelsReceived || identityConfirmed) {
        _rcState = CapabilityState::Unsupported;
        _rcDetail = tr("RC receiver input is not implemented in current VEGA ARIES firmware (0 active channels)");
    } else {
        _rcState = CapabilityState::Unknown;
        _rcDetail = tr("Awaiting RC_CHANNELS telemetry");
    }

    // 7. Flight Modes
    _currentFlightModeLabel = _vehicle->flightMode();
    if (_vehicle->firmwarePlugin() &&
        _vehicle->firmwarePlugin()->isCapable(_vehicle, FirmwarePlugin::SetFlightModeCapability)) {
        _flightModesState = CapabilityState::Supported;
        _flightModesDetail = tr("Flight mode selection supported");
    } else {
        _flightModesState = CapabilityState::Unsupported;
        _flightModesDetail = tr("Operational flight modes and MAV_CMD_DO_SET_MODE are unsupported by current firmware");
    }

    // 8. Motor Outputs
    if (haveSysStatus && (presentBits & MAV_SYS_STATUS_SENSOR_MOTOR_OUTPUTS)) {
        _motorOutputState = CapabilityState::Available;
        _motorOutputDetail = tr("Motor outputs advertised in SYS_STATUS");
    } else {
        _motorOutputState = CapabilityState::Unsupported;
        _motorOutputDetail = tr("No motor outputs or PWM/ESC mixer path wired in current VEGA ARIES firmware");
    }

    // 9. Safety / Arming
    if (_vehicle->readyToFlyAvailable()) {
        _armingState = CapabilityState::Available;
        _armingDetail = _vehicle->readyToFly() ? tr("Pre-arm checks passing") : tr("Pre-arm checks failing");
    } else {
        _armingState = CapabilityState::Unsupported;
        _armingDetail = tr("Arming state machine and pre-arm safety checks are unsupported (ARM_DISARM denied)");
    }

    // 10. Mission Support
    if (!_vehicle->capabilitiesKnown()) {
        _missionState = CapabilityState::Unknown;
        _missionDetail = tr("Awaiting AUTOPILOT_VERSION capability bits");
    } else if (_vehicle->capabilityBits() &
               (MAV_PROTOCOL_CAPABILITY_MISSION_INT | MAV_PROTOCOL_CAPABILITY_MISSION_FLOAT)) {
        _missionState = CapabilityState::Supported;
        _missionDetail = tr("Mission upload/execution advertised in AUTOPILOT_VERSION");
    } else {
        _missionState = CapabilityState::Unsupported;
        _missionDetail = tr("Mission protocol execution is not supported (MISSION_REQUEST_LIST returns count 0)");
    }

    // 11. Tuning
    _tuningState = CapabilityState::Unsupported;
    _tuningDetail = tr("Flight-control PID and rate tuning parameters are not exposed by current firmware");

    if (oldTuple != prevSnapshot) {
        emit capabilitiesChanged();
    }
}
