#include "VEGAParameterMetaData.h"

#include <QtCore/QJsonArray>
#include <QtCore/QJsonObject>

#include "QGCLoggingCategory.h"

using namespace Qt::StringLiterals;

QGC_LOGGING_CATEGORY(VEGAParameterMetaDataLog, "FirmwarePlugin.VEGAParameterMetaData")

VEGAParameterMetaData::VEGAParameterMetaData(QObject* parent)
    : ParameterMetaData(parent)
{
    qCDebug(VEGAParameterMetaDataLog) << this;
}

VEGAParameterMetaData::~VEGAParameterMetaData()
{
    qCDebug(VEGAParameterMetaDataLog) << this;
}

void VEGAParameterMetaData::parseParameterJson(const QJsonObject& json)
{
    const int version = json.value(u"version"_s).toInt();
    if (version < 1) {
        qCWarning(VEGAParameterMetaDataLog) << "Parameter JSON version too old:" << version;
        return;
    }

    const QJsonArray parameters = json.value(u"parameters"_s).toArray();
    for (const QJsonValue& paramVal : parameters) {
        if (!paramVal.isObject()) {
            continue;
        }

        const QJsonObject param = paramVal.toObject();
        const QString name = param.value(u"name"_s).toString();
        if (name.isEmpty()) {
            continue;
        }

        if (_paramJsonByName.contains(name)) {
            qCWarning(VEGAParameterMetaDataLog) << "Duplicate parameter:" << name;
        }
        _paramJsonByName.insert(name, param);
    }
}

FactMetaData* VEGAParameterMetaData::_lookupMetaData(const QString& name, FactMetaData::ValueType_t type)
{
    Q_UNUSED(type);

    const QJsonObject param = _paramJsonByName.take(name);
    if (param.isEmpty()) {
        return nullptr;
    }

    FactMetaData* const metaData = FactMetaData::createFromJsonObject(param, kEmptyDefines, this);
    if (metaData->name().isEmpty()) {
        qCWarning(VEGAParameterMetaDataLog) << "Skipping invalid parameter metadata:" << name;
        delete metaData;
        return nullptr;
    }
    return metaData;
}

void VEGAParameterMetaData::_postProcessMetaData(const QString& name, FactMetaData* metaData)
{
    if (metaData->category().isEmpty() || metaData->category() == FactMetaData::defaultCategory()) {
        metaData->setCategory(u"Standard"_s);
    }

    if (metaData->type() == FactMetaData::valueTypeInt32) {
        metaData->setDecimalPlaces(0);
    }

    // Equal-range parameters are read-only in VEGA sensor_compat.c, except FRAME_CLASS
    // which intentionally exposes a single valid value (Quad = 1) through frame validation.
    if ((metaData->rawMin() == metaData->rawMax()) && (name != QLatin1String("FRAME_CLASS"))) {
        metaData->setReadOnly(true);
    }

    if (metaData->volatileValue()) {
        metaData->setReadOnly(true);
    }
}
