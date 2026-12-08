#include "VEGAPluginTest.h"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstring>
#include <limits>

#include <QtCore/QFile>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonObject>
#include <QtCore/QPointer>
#include <QtCore/QRegularExpression>
#include <QtTest/QSignalSpy>
#include <QtTest/QTest>

#include "AutoPilotPlugin.h"
#include "Fact.h"
#include "FirmwarePlugin.h"
#include "Generic/GenericAutoPilotPlugin.h"
#include "MAVLinkLib.h"
#include "MockLink.h"
#include "ParameterManager.h"
#include "VEGAAutoPilotPlugin.h"
#include "VEGACapabilityModel.h"
#include "VEGAFirmwarePlugin.h"
#include "VEGAParameterController.h"
#include "Vehicle.h"

UT_REGISTER_TEST(VEGAPluginTest, TestLabel::Integration, TestLabel::Vehicle)

namespace {

struct FirmwareParamTruth
{
    int index;
    const char* name;
    qint32 defaultValue;
    qint32 minValue;
    qint32 maxValue;
    bool readOnly;
};

// Independent ground-truth mirror of VEGA ARIES firmware tables
// (comms/sensor_compat.c, common/board.h, sensors/sensor_filter.h, comms/frame_config.h).
constexpr std::array<FirmwareParamTruth, 52> kFirmwareParamTruth = {{
    {0, "GYRO_BIAS_X_MDPS", 0, -250000, 250000, false},
    {1, "GYRO_BIAS_Y_MDPS", 0, -250000, 250000, false},
    {2, "GYRO_BIAS_Z_MDPS", 0, -250000, 250000, false},
    {3, "ACCEL_BIAS_X_MG", 0, -2000, 2000, false},
    {4, "ACCEL_BIAS_Y_MG", 0, -2000, 2000, false},
    {5, "ACCEL_BIAS_Z_MG", 0, -2000, 2000, false},
    {6, "BARO_BASE_PA", 101325, 30000, 120000, false},
    {7, "CAL_SCHEMA", 1, 1, 1, true},
    {8, "MAG_SUPPORTED", 0, 0, 0, true},
    {9, "CAL_VOLATILE", 1, 1, 1, true},
    {10, "IMU_ACC_ALPHA", 8192, 1, 32768, false},
    {11, "IMU_GYR_ALPHA", 16384, 1, 32768, false},
    {12, "IMU_TMP_ALPHA", 4096, 1, 32768, false},
    {13, "IMU_ACC_MEDIAN", 0, 0, 1, false},
    {14, "IMU_GYR_MEDIAN", 0, 0, 1, false},
    {15, "IMU_ACC_MAX_MG", 4000, 500, 8000, false},
    {16, "IMU_GYR_MAX_MDPS", 300000, 1000, 500000, false},
    {17, "IMU_ACC_MAX_STEP", 0, 0, 4000, false},
    {18, "IMU_GYR_MAX_STEP", 0, 0, 300000, false},
    {19, "IMU_WARMUP", 4, 1, 64, false},
    {20, "IMU_BAD_MAX", 3, 1, 20, false},
    {21, "BARO_P_ALPHA", 6554, 1, 32768, false},
    {22, "BARO_T_ALPHA", 4096, 1, 32768, false},
    {23, "BARO_P_MEDIAN", 1, 0, 1, false},
    {24, "BARO_MIN_PA", 30000, 30000, 120000, false},
    {25, "BARO_MAX_PA", 120000, 30000, 120000, false},
    {26, "BARO_MAX_STEP_PA", 0, 0, 120000, false},
    {27, "BARO_WARMUP", 4, 1, 64, false},
    {28, "BARO_BAD_MAX", 3, 1, 20, false},
    {29, "SYS_CLK_HZ", 100000000, 100000000, 100000000, true},
    {30, "PERIPH_CLK_HZ", 100000000, 100000000, 100000000, true},
    {31, "CONSOLE_BAUD", 115200, 115200, 115200, true},
    {32, "MAVLINK_UART", 0, 0, 0, true},
    {33, "MAVLINK_BAUD", 115200, 115200, 115200, true},
    {34, "RC_UART", 2, 2, 2, true},
    {35, "RC_BAUD", 57600, 57600, 57600, true},
    {36, "RC_ENABLE", 1, 1, 1, true},
    {37, "GNSS_UART", 1, 1, 1, true},
    {38, "GNSS_BAUD", 9600, 9600, 9600, true},
    {39, "I2C_BUS", 1, 1, 1, true},
    {40, "I2C_HZ", 100000, 100000, 100000, true},
    {41, "LED_GPIO", 22, 22, 22, true},
    {42, "LOOP_PERIOD_US", 5000, 5000, 5000, true},
    {43, "LED_BLINK_MS", 500, 500, 500, true},
    {44, "BARO_POLL_MS", 50, 50, 50, true},
    {45, "ADC_POLL_MS", 50, 50, 50, true},
    {46, "HEALTH_POLL_MS", 50, 50, 50, true},
    {47, "IMU_CAL_SAMPLES", 50, 50, 50, true},
    {48, "BARO_CAL_SAMPLES", 10, 10, 10, true},
    {49, "GNSS_POLL_BYTES", 256, 256, 256, true},
    {50, "FRAME_CLASS", 1, 1, 1, false},
    {51, "FRAME_TYPE", 1, 0, 1, false},
}};

float makeRawFloatBitsFromInt32(qint32 intBits)
{
    float out = 0.0f;
    static_assert(sizeof(out) == sizeof(intBits));
    std::memcpy(&out, &intBits, sizeof(out));
    return out;
}

qint32 extractRawInt32BitsFromFloat(float value)
{
    qint32 bits = 0;
    static_assert(sizeof(bits) == sizeof(value));
    std::memcpy(&bits, &value, sizeof(bits));
    return bits;
}

}  // namespace

void VEGAPluginTest::_testCustomVersionDetection()
{
    // Confirmed VEGA ARIES custom firmware strings
    QVERIFY(VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ARIES020")));
    QVERIFY(VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ARIES021")));
    QVERIFY(VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ARIES999")));

    // Non-VEGA, malformed, or partial strings must never match
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QString()));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("0.0.0")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ARIES")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ARIES02")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ARIES0200")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("aries020")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("PX4")));
    QVERIFY(!VEGAFirmwarePlugin::isVegaCustomVersion(QStringLiteral("ArduPilot")));
}

void VEGAPluginTest::_testGenericAutopilotNotHijacked()
{
    ignoreLogMessage("ComponentInformation.RequestMetaDataTypeStateMachine", QtWarningMsg,
                     QRegularExpression(QStringLiteral("COMP_METADATA_TYPE_GENERAL : failed to load metadata")));
    _connectMockLink(MAV_AUTOPILOT_GENERIC);
    QVERIFY(_vehicle);

    QCOMPARE(_vehicle->firmwareType(), MAV_AUTOPILOT_GENERIC);
    QVERIFY(!_vehicle->vegaFirmware());
    QVERIFY(_vehicle->firmwareTypeString() != QStringLiteral("VEGA ARIES"));
    QVERIFY(qobject_cast<VEGAFirmwarePlugin*>(_vehicle->firmwarePlugin()) == nullptr);
    QVERIFY(qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin()) == nullptr);
    QVERIFY(qobject_cast<GenericAutoPilotPlugin*>(_vehicle->autopilotPlugin()) != nullptr);
}

void VEGAPluginTest::_testVegaAriesIdentificationAndCapabilities()
{
    _connectMockLink(MAV_AUTOPILOT_GENERIC, MockConfiguration::FailNone, MockConfiguration::OptionVegaAries);
    QVERIFY(_vehicle);
    QVERIFY(waitForParametersReady());

    // Genuine identity preservation
    QCOMPARE(_vehicle->firmwareType(), MAV_AUTOPILOT_GENERIC);
    QCOMPARE(_vehicle->vehicleType(), MAV_TYPE_QUADROTOR);
    QVERIFY(_vehicle->vegaFirmware());
    QCOMPARE(_vehicle->firmwareTypeString(), QStringLiteral("VEGA ARIES"));
    QCOMPARE(_vehicle->gitHash(), QStringLiteral("ARIES020"));
    QCOMPARE(_vehicle->firmwareMajorVersion(), 0);
    QCOMPARE(_vehicle->firmwareMinorVersion(), 2);
    QCOMPARE(_vehicle->firmwarePatchVersion(), 0);

    // VEGA plugins and component model attached
    auto* const fwPlugin = qobject_cast<VEGAFirmwarePlugin*>(_vehicle->firmwarePlugin());
    QVERIFY(fwPlugin != nullptr);
    QVERIFY(fwPlugin->flightModes(_vehicle).isEmpty());
    QCOMPARE(fwPlugin->flightMode(0, 0), QStringLiteral("PreFlight"));
    QVERIFY(!fwPlugin->isCapable(_vehicle, FirmwarePlugin::SetFlightModeCapability));
    QVERIFY(!fwPlugin->MAV_CMD_DO_SET_MODE_is_supported());

    auto* const autoPilot = qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin());
    QVERIFY(autoPilot != nullptr);
    QCOMPARE(autoPilot->vehicleComponents().size(), 8);

    // Verify 52 VEGA INT32 parameters and metadata enum decoding
    ParameterManager* const paramMgr = _vehicle->parameterManager();
    QVERIFY(paramMgr->parametersReady());
    Fact* const frameClassFact =
        paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("FRAME_CLASS"));
    Fact* const frameTypeFact =
        paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("FRAME_TYPE"));
    QVERIFY(frameClassFact != nullptr);
    QVERIFY(frameTypeFact != nullptr);
    QCOMPARE(frameClassFact->rawValue().toInt(), 1);
    QCOMPARE(frameTypeFact->rawValue().toInt(), 1);
    QCOMPARE(frameClassFact->enumOrValueString(), QStringLiteral("Quad"));
    QCOMPARE(frameTypeFact->enumOrValueString(), QStringLiteral("X"));

    // Verify evidence-based capability states (wait for 1Hz SYS_STATUS telemetry)
    VEGACapabilityModel* const caps = autoPilot->capabilities();
    QVERIFY(caps != nullptr);
    QTRY_COMPARE_WITH_TIMEOUT(caps->imuState(), VEGACapabilityModel::CapabilityState::Available,
                              TestTimeout::mediumMs());

    QCOMPARE(caps->connectionState(), VEGACapabilityModel::CapabilityState::Connected);
    QCOMPARE(caps->firmwareIdentityState(), VEGACapabilityModel::CapabilityState::Available);
    QCOMPARE(caps->firmwareIdentityString(), QStringLiteral("ARIES020"));
    QCOMPARE(caps->firmwareVersionString(), QStringLiteral("0.2.0"));

    QCOMPARE(caps->parametersState(), VEGACapabilityModel::CapabilityState::Available);
    QCOMPARE(caps->parameterCount(), 52);
    QCOMPARE(caps->parametersVolatile(), true);

    QCOMPARE(caps->frameParamState(), VEGACapabilityModel::CapabilityState::Available);
    QCOMPARE(caps->frameOperationalState(), VEGACapabilityModel::CapabilityState::NotYetVerified);
    QCOMPARE(caps->frameClassValue(), 1);
    QCOMPARE(caps->frameClassLabel(), QStringLiteral("Quad (1)"));
    QCOMPARE(caps->frameTypeValue(), 1);
    QCOMPARE(caps->frameTypeLabel(), QStringLiteral("X (1)"));

    QCOMPARE(caps->baroState(), VEGACapabilityModel::CapabilityState::Available);
    QCOMPARE(caps->gnssState(), VEGACapabilityModel::CapabilityState::NotDetected);
    QCOMPARE(caps->magState(), VEGACapabilityModel::CapabilityState::Unsupported);
    QCOMPARE(caps->batteryState(), VEGACapabilityModel::CapabilityState::NotDetected);
    QCOMPARE(caps->rcState(), VEGACapabilityModel::CapabilityState::Unsupported);
    QCOMPARE(caps->flightModesState(), VEGACapabilityModel::CapabilityState::Unsupported);
    QCOMPARE(caps->motorOutputState(), VEGACapabilityModel::CapabilityState::Unsupported);
    QCOMPARE(caps->armingState(), VEGACapabilityModel::CapabilityState::Unsupported);
    QCOMPARE(caps->missionState(), VEGACapabilityModel::CapabilityState::Unsupported);
    QCOMPARE(caps->tuningState(), VEGACapabilityModel::CapabilityState::Unsupported);

    // Verify dynamic reactivity when FRAME_TYPE changes from X (1) to Plus (0)
    // Wait for vehicle read-back confirmation and pending write completion before link teardown.
    QSignalSpy vehicleUpdatedSpy(frameTypeFact, &Fact::vehicleUpdated);
    QVERIFY(vehicleUpdatedSpy.isValid());
    frameTypeFact->setRawValue(0);
    QTRY_COMPARE_WITH_TIMEOUT(caps->frameTypeLabel(), QStringLiteral("Plus (0)"), TestTimeout::mediumMs());
    QCOMPARE(caps->frameTypeValue(), 0);
    QTRY_VERIFY_WITH_TIMEOUT((vehicleUpdatedSpy.count() >= 1) && !paramMgr->pendingWrites(), TestTimeout::mediumMs());
}

void VEGAPluginTest::_testParameterMetadataAndMockLinkConsistency()
{
    // 1. Validate VEGAParameterFactMetaData.json against independent firmware truth
    QFile jsonFile(QStringLiteral(":/FirmwarePlugin/VEGA/VEGAParameterFactMetaData.json"));
    QVERIFY2(jsonFile.open(QFile::ReadOnly), "Could not open VEGA metadata JSON resource");
    QJsonParseError jsonErr{};
    const QJsonDocument doc = QJsonDocument::fromJson(jsonFile.readAll(), &jsonErr);
    QVERIFY2(jsonErr.error == QJsonParseError::NoError, qPrintable(jsonErr.errorString()));

    const QJsonArray params = doc.object().value(QStringLiteral("parameters")).toArray();
    QCOMPARE(params.size(), static_cast<int>(kFirmwareParamTruth.size()));

    for (size_t i = 0; i < kFirmwareParamTruth.size(); ++i) {
        const FirmwareParamTruth& truth = kFirmwareParamTruth[i];
        const QJsonObject obj = params.at(static_cast<int>(i)).toObject();
        QCOMPARE(obj.value(QStringLiteral("name")).toString(), QLatin1String(truth.name));
        QCOMPARE(obj.value(QStringLiteral("type")).toString(), QStringLiteral("Int32"));
        QCOMPARE(obj.value(QStringLiteral("decimalPlaces")).toInt(-1), 0);
        QCOMPARE(static_cast<qint32>(obj.value(QStringLiteral("default")).toInteger()), truth.defaultValue);
        QCOMPARE(static_cast<qint32>(obj.value(QStringLiteral("min")).toInteger()), truth.minValue);
        QCOMPARE(static_cast<qint32>(obj.value(QStringLiteral("max")).toInteger()), truth.maxValue);
        QCOMPARE(obj.value(QStringLiteral("readOnly")).toBool(), truth.readOnly);
        QVERIFY(!obj.contains(QStringLiteral("volatile")) || obj.value(QStringLiteral("volatile")).toBool());
    }

    // 2. Validate VegaMockLink.params row count, order, Int32 MAV_PARAM_TYPE (6), and defaults
    QFile mockFile(QStringLiteral(":/MockLink/VegaMockLink.params"));
    QVERIFY2(mockFile.open(QFile::ReadOnly), "Could not open VegaMockLink.params");
    QList<QStringList> rows;
    while (!mockFile.atEnd()) {
        const QString line = QString::fromUtf8(mockFile.readLine()).trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#'))) {
            continue;
        }
        rows.append(line.split(QLatin1Char('\t')));
    }
    QCOMPARE(rows.size(), static_cast<int>(kFirmwareParamTruth.size()));

    for (size_t i = 0; i < kFirmwareParamTruth.size(); ++i) {
        const FirmwareParamTruth& truth = kFirmwareParamTruth[i];
        const QStringList& cols = rows.at(static_cast<int>(i));
        QCOMPARE(cols.size(), 5);
        QCOMPARE(cols.at(0).toInt(), 1);
        QCOMPARE(cols.at(1).toInt(), 1);
        QCOMPARE(cols.at(2), QLatin1String(truth.name));
        QCOMPARE(cols.at(3).toInt(), truth.defaultValue);
        QCOMPARE(cols.at(4).toInt(), static_cast<int>(MAV_PARAM_TYPE_INT32));
    }

    // 3. Connect live VEGA MockLink and confirm VEGAParameterController matches metadata & FactMetaData
    _connectMockLink(MAV_AUTOPILOT_GENERIC, MockConfiguration::FailNone, MockConfiguration::OptionVegaAries);
    QVERIFY(waitForParametersReady());

    auto* const autoPilot = qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin());
    QVERIFY(autoPilot);
    VEGAParameterController* const ctrl = autoPilot->parameterController();
    QVERIFY(ctrl);
    QCOMPARE(ctrl->expectedCount(), 52);
    QCOMPARE(ctrl->loadedCount(), 52);
    QCOMPARE(ctrl->missingCount(), 0);
    QCOMPARE(ctrl->readState(), VEGAParameterController::ReadState::Loaded);

    ParameterManager* const paramMgr = _vehicle->parameterManager();
    for (const FirmwareParamTruth& truth : kFirmwareParamTruth) {
        const QString name = QLatin1String(truth.name);
        VEGAParameterEntry* const entry = ctrl->entryForName(name);
        QVERIFY2(entry != nullptr, truth.name);
        QVERIFY(entry->presentOnVehicle());
        QCOMPARE(entry->index(), truth.index);
        QCOMPARE(entry->confirmedValue(), truth.defaultValue);
        QCOMPARE(entry->defaultValue(), truth.defaultValue);
        QCOMPARE(entry->minValue(), truth.minValue);
        QCOMPARE(entry->maxValue(), truth.maxValue);
        QCOMPARE(entry->readOnly(), truth.readOnly);

        Fact* const fact = paramMgr->getParameter(ParameterManager::defaultComponentId, name);
        QVERIFY(fact != nullptr);
        QCOMPARE(fact->type(), FactMetaData::valueTypeInt32);
        QCOMPARE(fact->rawValue().toInt(), truth.defaultValue);
        QCOMPARE(fact->metaData()->readOnly(), truth.readOnly);
    }

    // Verify discrete enum metadata ("values") and confirmedDisplayValue formatting
    VEGAParameterEntry* const frameTypeEntry = ctrl->entryForName(QStringLiteral("FRAME_TYPE"));
    QVERIFY(frameTypeEntry != nullptr);
    QVERIFY(frameTypeEntry->hasEnumValues());
    QCOMPARE(frameTypeEntry->enumOptions().size(), 2);
    QCOMPARE(frameTypeEntry->confirmedDisplayValue(), QStringLiteral("X (1)"));

    VEGAParameterEntry* const frameClassEntry = ctrl->entryForName(QStringLiteral("FRAME_CLASS"));
    QVERIFY(frameClassEntry != nullptr);
    QVERIFY(frameClassEntry->hasEnumValues());
    QCOMPARE(frameClassEntry->enumOptions().size(), 1);
    QCOMPARE(frameClassEntry->confirmedDisplayValue(), QStringLiteral("Quad (1)"));

    VEGAParameterEntry* const imuMedianEntry = ctrl->entryForName(QStringLiteral("IMU_ACC_MEDIAN"));
    QVERIFY(imuMedianEntry != nullptr);
    QVERIFY(imuMedianEntry->hasEnumValues());
    QCOMPARE(imuMedianEntry->enumOptions().size(), 2);
    QCOMPARE(imuMedianEntry->confirmedDisplayValue(), QStringLiteral("Disabled (0)"));

    VEGAParameterEntry* const imuWarmupEntry = ctrl->entryForName(QStringLiteral("IMU_WARMUP"));
    QVERIFY(imuWarmupEntry != nullptr);
    QVERIFY(!imuWarmupEntry->hasEnumValues());
    QVERIFY(imuWarmupEntry->enumOptions().isEmpty());
    QCOMPARE(imuWarmupEntry->confirmedDisplayValue(), QStringLiteral("4"));
}

void VEGAPluginTest::_testWireEncodingAndDecoding()
{
    // Direct test vectors matching VEGA firmware put_f32((float)val) / get_f32() with MAV_PARAM_TYPE_INT32.
    struct WireVector
    {
        qint32 intVal;
        float expectedWireFloat;
    };

    const std::array<WireVector, 7> vectors = {{
        {0, 0.0f},
        {1, 1.0f},
        {-1, -1.0f},
        {-250000, -250000.0f},
        {100000000, 100000000.0f},
        {16777216, 16777216.0f},
        {-16777216, -16777216.0f},
    }};

    for (const WireVector& vec : vectors) {
        float wireFloat = 0.0f;
        QVERIFY(VEGAFirmwarePlugin::encodeVegaInt32AsFloat(vec.intVal, wireFloat));
        QCOMPARE(wireFloat, vec.expectedWireFloat);

        qint32 decoded = 0;
        QVERIFY(VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(wireFloat, decoded));
        QCOMPARE(decoded, vec.intVal);

        // Build incoming PARAM_VALUE as real firmware transmits it (IEEE754 float in payload, MAV_PARAM_TYPE_INT32)
        mavlink_message_t incomingMsg{};
        (void) mavlink_msg_param_value_pack_chan(1, MAV_COMP_ID_AUTOPILOT1, 0, &incomingMsg, "SYS_CLK_HZ",
                                                 vec.expectedWireFloat, MAV_PARAM_TYPE_INT32, 52, 29);
        QVERIFY(VEGAFirmwarePlugin::convertIncomingParamValueMessage(&incomingMsg, MAV_COMP_ID_AUTOPILOT1));

        mavlink_param_value_t adaptedIn{};
        mavlink_msg_param_value_decode(&incomingMsg, &adaptedIn);
        QCOMPARE(adaptedIn.param_type, static_cast<uint8_t>(MAV_PARAM_TYPE_INT32));
        QCOMPARE(extractRawInt32BitsFromFloat(adaptedIn.param_value), vec.intVal);

        // Build outgoing PARAM_SET as QGC ParameterManager encodes it (bit-wise int32 union)
        mavlink_message_t outgoingMsg{};
        (void) mavlink_msg_param_set_pack_chan(255, MAV_COMP_ID_MISSIONPLANNER, 0, &outgoingMsg, 1,
                                               MAV_COMP_ID_AUTOPILOT1, "SYS_CLK_HZ",
                                               makeRawFloatBitsFromInt32(vec.intVal), MAV_PARAM_TYPE_INT32);
        QVERIFY(VEGAFirmwarePlugin::convertOutgoingParamSetMessage(&outgoingMsg, 0, MAV_COMP_ID_AUTOPILOT1));

        mavlink_param_set_t adaptedOut{};
        mavlink_msg_param_set_decode(&outgoingMsg, &adaptedOut);
        QCOMPARE(adaptedOut.param_type, static_cast<uint8_t>(MAV_PARAM_TYPE_INT32));
        QCOMPARE(adaptedOut.param_value, vec.expectedWireFloat);
    }

    // Invalid wire floats must be rejected safely without throwing or corrupting output
    qint32 rejectedOut = 42;
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(std::numeric_limits<float>::quiet_NaN(), rejectedOut));
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(std::numeric_limits<float>::infinity(), rejectedOut));
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(-std::numeric_limits<float>::infinity(), rejectedOut));
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(1.5f, rejectedOut));
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(-0.25f, rejectedOut));
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(2147483648.0f, rejectedOut));
    QVERIFY(!VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(-2147483904.0f, rejectedOut));
    QCOMPARE(rejectedOut, 42);

    qint32 intMinOut = 0;
    QVERIFY(VEGAFirmwarePlugin::decodeVegaFloatEncodedInt32(-2147483648.0f, intMinOut));
    QCOMPARE(intMinOut, std::numeric_limits<qint32>::min());

    // Incoming invalid float-encoded PARAM_VALUE returns false and ignores REAL32 messages
    mavlink_message_t badIncoming{};
    (void) mavlink_msg_param_value_pack_chan(1, MAV_COMP_ID_AUTOPILOT1, 0, &badIncoming, "BARO_POLL_MS", 1.5f,
                                             MAV_PARAM_TYPE_INT32, 52, 44);
    ignoreLogMessage("FirmwarePlugin.VEGAFirmwarePlugin", QtWarningMsg,
                     QRegularExpression(QStringLiteral("Rejected non-exact VEGA float-encoded Int32")));
    QVERIFY(!VEGAFirmwarePlugin::convertIncomingParamValueMessage(&badIncoming, MAV_COMP_ID_AUTOPILOT1));

    mavlink_message_t real32Msg{};
    (void) mavlink_msg_param_value_pack_chan(1, MAV_COMP_ID_AUTOPILOT1, 0, &real32Msg, "SOME_FLOAT", 3.25f,
                                             MAV_PARAM_TYPE_REAL32, 1, 0);
    QVERIFY(!VEGAFirmwarePlugin::convertIncomingParamValueMessage(&real32Msg, MAV_COMP_ID_AUTOPILOT1));
}

void VEGAPluginTest::_testParameterReadLifecycleAndFaults()
{
    // 1. Out-of-order + duplicate packet stream
    _connectMockLink(MAV_AUTOPILOT_GENERIC, MockConfiguration::FailNone, MockConfiguration::OptionVegaAries);
    QVERIFY(waitForParametersReady());

    auto* const autoPilot = qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin());
    VEGAParameterController* const ctrl = autoPilot->parameterController();
    QVERIFY(ctrl);

    _mockLink->setVegaOutOfOrderParamStream(true);
    _mockLink->setVegaDuplicateParamStreamIndex(5);
    ctrl->refreshParameters();
    QCOMPARE(ctrl->readState(), VEGAParameterController::ReadState::Loading);

    QTRY_COMPARE_WITH_TIMEOUT(ctrl->readState(), VEGAParameterController::ReadState::Loaded, TestTimeout::mediumMs());
    QCOMPARE(ctrl->loadedCount(), 52);
    QCOMPARE(ctrl->missingCount(), 0);
    QCOMPARE(ctrl->entryForName(QStringLiteral("SYS_CLK_HZ"))->confirmedValue(), 100000000);
    QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedValue(), 1);
    _disconnectMockLink();

    // 2. Partial/missing parameter -> PartialMissing
    expectLogMessage("FactSystem.ParameterManager", QtWarningMsg,
                     QRegularExpression(QStringLiteral(
                         "The following parameter indices could not be loaded after the maximum number of retries:")));
    expectAppMessage(
        QRegularExpression(QStringLiteral("was unable to retrieve the full set of parameters from vehicle")));
    _connectMockLink(MAV_AUTOPILOT_GENERIC, MockConfiguration::FailMissingParamOnAllRequests,
                     MockConfiguration::OptionVegaAries);
    QVERIFY(waitForParametersReady(TestTimeout::longMs()));

    auto* const partialPlugin = qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin());
    VEGAParameterController* const partialCtrl = partialPlugin->parameterController();
    QTRY_COMPARE_WITH_TIMEOUT(partialCtrl->readState(), VEGAParameterController::ReadState::PartialMissing,
                              TestTimeout::mediumMs());
    QCOMPARE(partialCtrl->loadedCount(), 51);
    QCOMPARE(partialCtrl->missingCount(), 1);
    QVERIFY(partialCtrl->missingParameterNames().contains(QStringLiteral("BARO_POLL_MS")));
    QVERIFY(!partialCtrl->entryForName(QStringLiteral("BARO_POLL_MS"))->presentOnVehicle());
    QCoreApplication::processEvents();
    verifyExpectedLogMessage();
    verifyExpectedLogMessage();
    _disconnectMockLink();

    // 3. Initial request timeout (no response to PARAM_REQUEST_LIST)
    _connectMockLink(MAV_AUTOPILOT_GENERIC, MockConfiguration::FailParamNoResponseToRequestList,
                     MockConfiguration::OptionVegaAries);
    QVERIFY(_vehicle);
    auto* const toutPlugin = qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin());
    VEGAParameterController* const toutCtrl = toutPlugin->parameterController();
    QTRY_COMPARE_WITH_TIMEOUT(toutCtrl->readState(), VEGAParameterController::ReadState::FailedTimeout,
                              TestTimeout::longMs());
    QCOMPARE(toutCtrl->loadedCount(), 0);

    // 4. Disconnect transition -> Disconnected cleanly
    _disconnectMockLink();
}

void VEGAPluginTest::_testParameterWriteValidationRejectionTimeoutAndReboot()
{
    _connectMockLink(MAV_AUTOPILOT_GENERIC, MockConfiguration::FailNone, MockConfiguration::OptionVegaAries);
    QVERIFY(waitForParametersReady());

    auto* const autoPilot = qobject_cast<VEGAAutoPilotPlugin*>(_vehicle->autopilotPlugin());
    VEGAParameterController* const ctrl = autoPilot->parameterController();
    VEGACapabilityModel* const caps = autoPilot->capabilities();
    ParameterManager* const paramMgr = _vehicle->parameterManager();
    QVERIFY(ctrl && caps && paramMgr);

    // --- A. Local validation rejections (must NOT transmit PARAM_SET or alter confirmedValue) ---
    const int txBefore = _mockLink->receivedMavlinkMessageCount(MAVLINK_MSG_ID_PARAM_SET);

    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("IMU_WARMUP"), QStringLiteral("abc")));
    QVERIFY(!ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->draftValid());

    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("IMU_WARMUP"), QStringLiteral("12.5")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("IMU_WARMUP"), QStringLiteral("")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("IMU_WARMUP"), QStringLiteral("65")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("FRAME_CLASS"), QStringLiteral("2")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("FRAME_TYPE"), QStringLiteral("3")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("BARO_MIN_PA"), QStringLiteral("120000")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("BARO_MAX_PA"), QStringLiteral("30000")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("SYS_CLK_HZ"), QStringLiteral("50000000")));
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("BARO_POLL_MS"), QStringLiteral("100")));

    QCOMPARE(_mockLink->receivedMavlinkMessageCount(MAVLINK_MSG_ID_PARAM_SET), txBefore);
    QCOMPARE(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->confirmedValue(), 4);
    ctrl->revertDraft(QStringLiteral("IMU_WARMUP"));
    ctrl->revertDraft(QStringLiteral("BARO_MIN_PA"));
    ctrl->revertDraft(QStringLiteral("BARO_MAX_PA"));

    // --- B. Valid writable parameter update -> confirmed in RAM + mandatory notice ---
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("IMU_WARMUP"), QStringLiteral("12")));
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->writeState(),
                              static_cast<int>(VEGAParameterController::WriteState::WriteConfirmed),
                              TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->confirmedValue(), 12);
    QCOMPARE(ctrl->lastBannerMessage(),
             QStringLiteral("Parameter updated in firmware RAM. This change will not survive a reboot."));

    // --- C. Duplicate ACK handled cleanly ---
    _mockLink->setVegaParamSetDuplicateAck(true);
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("BARO_WARMUP"), QStringLiteral("8")));
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("BARO_WARMUP"))->writeState(),
                              static_cast<int>(VEGAParameterController::WriteState::WriteConfirmed),
                              TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_WARMUP"))->confirmedValue(), 8);
    _mockLink->setVegaParamSetDuplicateAck(false);

    // --- D. Wrong-type ACK rejection ---
    _mockLink->setVegaParamSetWrongTypeAck(true);
    ignoreLogMessage("FactSystem.ParameterManager", QtWarningMsg,
                     QRegularExpression(QStringLiteral("QVariant type mismatch on PARAM_VALUE ack")));
    ignoreLogMessage(
        "Utilities.StateMachine.QGCStateMachine", QtWarningMsg,
        QRegularExpression(QStringLiteral("Timeout \"ParameterManager PARAM_SET:WaitForParamResponseState\"")));
    expectAppMessage(QRegularExpression(QStringLiteral("Parameter write failed")));
    QSignalSpy paramSetFailureSpy(paramMgr, &ParameterManager::_paramSetFailure);
    QVERIFY(paramSetFailureSpy.isValid());
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("IMU_BAD_MAX"), QStringLiteral("7")));
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("IMU_BAD_MAX"))->writeState(),
                              static_cast<int>(VEGAParameterController::WriteState::WriteRejected),
                              TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("IMU_BAD_MAX"))->confirmedValue(), 3);
    QTRY_VERIFY_WITH_TIMEOUT((paramSetFailureSpy.count() >= 1) && !paramMgr->pendingWrites(), TestTimeout::mediumMs());
    QCoreApplication::processEvents();
    verifyExpectedLogMessage();
    _mockLink->setVegaParamSetWrongTypeAck(false);
    ctrl->revertDraft(QStringLiteral("IMU_BAD_MAX"));

    // --- E. Firmware rejection echoing old value + STATUSTEXT (bypassing local validation) ---
    Fact* const rawFrameTypeFact =
        paramMgr->getParameter(ParameterManager::defaultComponentId, QStringLiteral("FRAME_TYPE"));
    QVERIFY(rawFrameTypeFact);
    paramSetFailureSpy.clear();
    expectAppMessage(QRegularExpression(QStringLiteral("Parameter write failed")));
    ctrl->setDraftText(QStringLiteral("FRAME_TYPE"), QStringLiteral("0"));
    rawFrameTypeFact->setRawValue(77);
    QTRY_COMPARE_WITH_TIMEOUT(caps->frameTypeValue(), 1, TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedValue(), 1);
    QTRY_VERIFY_WITH_TIMEOUT((paramSetFailureSpy.count() >= 1) && !paramMgr->pendingWrites(), TestTimeout::mediumMs());
    QCoreApplication::processEvents();
    verifyExpectedLogMessage();
    ctrl->revertDraft(QStringLiteral("FRAME_TYPE"));

    // --- F. Pending state + Concurrent write guard + WriteTimedOut + Retry + Late ACK ---
    _mockLink->setParamSetFailureMode(MockLink::FailParamSetNoAck);
    paramSetFailureSpy.clear();
    expectAppMessage(QRegularExpression(QStringLiteral("Parameter write failed")));
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("BARO_BASE_PA"), QStringLiteral("100500")));
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->writeState(),
             static_cast<int>(VEGAParameterController::WriteState::WritePending));
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->confirmedValue(), 101325);

    // Concurrent write on another parameter must be blocked cleanly
    QVERIFY(!ctrl->applyParameterValue(QStringLiteral("BARO_BAD_MAX"), QStringLiteral("6")));
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BAD_MAX"))->confirmedValue(), 3);

    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->writeState(),
                              static_cast<int>(VEGAParameterController::WriteState::WriteTimedOut),
                              TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->confirmedValue(), 101325);
    QTRY_VERIFY_WITH_TIMEOUT((paramSetFailureSpy.count() >= 1) && !ctrl->writeInProgress(), TestTimeout::mediumMs());
    QCoreApplication::processEvents();
    verifyExpectedLogMessage();

    // Retry succeeds once ACK path is restored
    _mockLink->setParamSetFailureMode(MockLink::FailParamSetNone);
    QVERIFY(ctrl->retryWrite(QStringLiteral("BARO_BASE_PA")));
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->writeState(),
                              static_cast<int>(VEGAParameterController::WriteState::WriteConfirmed),
                              TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->confirmedValue(), 100500);

    // Late ACK arriving AFTER timeout syncs confirmed value cleanly without crashing
    _mockLink->setParamSetFailureMode(MockLink::FailParamSetNoAck);
    paramSetFailureSpy.clear();
    expectAppMessage(QRegularExpression(QStringLiteral("Parameter write failed")));
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("BARO_BAD_MAX"), QStringLiteral("6")));
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("BARO_BAD_MAX"))->writeState(),
                              static_cast<int>(VEGAParameterController::WriteState::WriteTimedOut),
                              TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BAD_MAX"))->confirmedValue(), 3);
    QTRY_VERIFY_WITH_TIMEOUT(paramSetFailureSpy.count() >= 1, TestTimeout::mediumMs());
    QCoreApplication::processEvents();
    verifyExpectedLogMessage();
    _mockLink->setParamSetFailureMode(MockLink::FailParamSetNone);
    _mockLink->emitVegaSyntheticParamValue(QStringLiteral("BARO_BAD_MAX"), 6, MAV_PARAM_TYPE_INT32);
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->entryForName(QStringLiteral("BARO_BAD_MAX"))->confirmedValue(), 6,
                              TestTimeout::mediumMs());

    // --- G. Frame change + RAM-only Reboot resets edits back to firmware defaults ---
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("FRAME_TYPE"), QStringLiteral("0")));
    QTRY_COMPARE_WITH_TIMEOUT(caps->frameTypeValue(), 0, TestTimeout::mediumMs());
    QCOMPARE(caps->frameTypeLabel(), QStringLiteral("Plus (0)"));
    QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedValue(), 0);
    QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedDisplayValue(), QStringLiteral("Plus (0)"));
    QTRY_VERIFY_WITH_TIMEOUT(!ctrl->writeInProgress(), TestTimeout::mediumMs());

    _mockLink->simulateVegaReboot();
    ctrl->refreshParameters();
    QTRY_COMPARE_WITH_TIMEOUT(ctrl->readState(), VEGAParameterController::ReadState::Loaded, TestTimeout::mediumMs());
    QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedValue(), 1);
    QCOMPARE(ctrl->entryForName(QStringLiteral("FRAME_TYPE"))->confirmedDisplayValue(), QStringLiteral("X (1)"));
    QCOMPARE(caps->frameTypeValue(), 1);
    QCOMPARE(caps->frameTypeLabel(), QStringLiteral("X (1)"));
    QCOMPARE(ctrl->entryForName(QStringLiteral("IMU_WARMUP"))->confirmedValue(), 4);
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BASE_PA"))->confirmedValue(), 101325);
    QCOMPARE(ctrl->entryForName(QStringLiteral("BARO_BAD_MAX"))->confirmedValue(), 3);

    // --- H. Disconnect during pending write transitions cleanly to ConnectionLost ---
    _mockLink->setParamSetFailureMode(MockLink::FailParamSetNoAck);
    VEGAParameterEntry* const imuEntry = ctrl->entryForName(QStringLiteral("IMU_WARMUP"));
    QVERIFY(imuEntry != nullptr);
    QVERIFY(ctrl->applyParameterValue(QStringLiteral("IMU_WARMUP"), QStringLiteral("16")));
    QCOMPARE(imuEntry->writeState(), static_cast<int>(VEGAParameterController::WriteState::WritePending));
    QCOMPARE(imuEntry->confirmedValue(), 4);

    QPointer<VEGAParameterController> ctrlPtr(ctrl);
    QPointer<VEGAParameterEntry> entryPtr(imuEntry);
    bool sawConnectionLost = false;
    qint32 confirmedAtConnectionLost = -1;
    QObject::connect(imuEntry, &VEGAParameterEntry::entryChanged, this, [&]() {
        if (entryPtr &&
            (entryPtr->writeState() == static_cast<int>(VEGAParameterController::WriteState::ConnectionLost))) {
            sawConnectionLost = true;
            confirmedAtConnectionLost = entryPtr->confirmedValue();
        }
    });

    ignoreLogMessage("Utilities.StateMachine.QGCStateMachine", QtWarningMsg,
                     QRegularExpression(QStringLiteral("No active link available to send MAVLink message")));
    ignoreLogMessage("API.QGCApplication.AppMessage", QtDebugMsg,
                     QRegularExpression(QStringLiteral("Parameter (write|read) failed: param: IMU_WARMUP")));
    _disconnectMockLink();
    QVERIFY(sawConnectionLost);
    QCOMPARE(confirmedAtConnectionLost, 4);
    QTRY_VERIFY_WITH_TIMEOUT(ctrlPtr.isNull() && entryPtr.isNull(), TestTimeout::mediumMs());
}
