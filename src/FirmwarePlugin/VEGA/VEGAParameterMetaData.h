#pragma once

#include <QtCore/QHash>
#include <QtCore/QJsonObject>

#include "ParameterMetaData.h"

/// Parameter metadata loader for VEGA ARIES flight controller parameters.
class VEGAParameterMetaData : public ParameterMetaData
{
    Q_DECLARE_TR_FUNCTIONS(VEGAParameterMetaData)

public:
    explicit VEGAParameterMetaData(QObject* parent = nullptr);
    ~VEGAParameterMetaData() override;

protected:
    void parseParameterJson(const QJsonObject& json) override;
    FactMetaData* _lookupMetaData(const QString& name, FactMetaData::ValueType_t type) override;
    void _postProcessMetaData(const QString& name, FactMetaData* metaData) override;

private:
    QHash<QString, QJsonObject> _paramJsonByName;
};
