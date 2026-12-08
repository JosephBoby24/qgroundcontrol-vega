#include "VEGATelemetryLogAnalyzer.h"

#include <cmath>
#include <cstring>

#include <QtCore/QFile>
#include <QtCore/QFileInfo>
#include <QtCore/QVariantMap>
#include <QtCore/QtEndian>

#include "AppSettings.h"
#include "LinkManager.h"
#include "MAVLinkLib.h"
#include "QGCLoggingCategory.h"
#include "SettingsManager.h"

QGC_LOGGING_CATEGORY(VEGATelemetryLogAnalyzerLog, "AutoPilotPlugins.VEGA.VEGATelemetryLogAnalyzer")

namespace {

constexpr qsizetype kTimestampBytes = sizeof(quint64);
constexpr qint64 kMicrosecondsPerMillisecond = 1000;

QString telemetryLogStatusText(const mavlink_statustext_t& msg)
{
    const size_t len = strnlen(msg.text, sizeof(msg.text));
    return QString::fromUtf8(msg.text, static_cast<int>(len)).trimmed();
}

QString telemetryLogCustomVersion(const mavlink_autopilot_version_t& version)
{
    const char* const raw = reinterpret_cast<const char*>(version.flight_custom_version);
    const size_t len = strnlen(raw, sizeof(version.flight_custom_version));
    return QString::fromLatin1(raw, static_cast<int>(len));
}

}  // namespace

VEGATelemetryLogAnalyzer::VEGATelemetryLogAnalyzer(QObject* parent)
    : QObject(parent)
{}

VEGATelemetryLogAnalyzer::~VEGATelemetryLogAnalyzer()
{
    if (_mavlinkChannel != LinkManager::invalidMavlinkChannel()) {
        if (LinkManager* const linkMgr = LinkManager::instance()) {
            linkMgr->freeMavlinkChannel(_mavlinkChannel);
        }
    }
}

void VEGATelemetryLogAnalyzer::clear()
{
    _resetResults();
    emit analysisChanged();
}

QString VEGATelemetryLogAnalyzer::defaultLogDirectory() const
{
    AppSettings* const appSettings = SettingsManager::instance()->appSettings();
    return appSettings ? appSettings->telemetrySavePath() : QString();
}

double VEGATelemetryLogAnalyzer::groundSpeedAvgMs() const
{
    if (_groundSpeedSampleCount <= 0) {
        return 0.0;
    }

    return _groundSpeedSumMs / static_cast<double>(_groundSpeedSampleCount);
}

QString VEGATelemetryLogAnalyzer::summaryText() const
{
    if (!_errorString.isEmpty()) {
        return _errorString;
    }

    if (!_analysisComplete) {
        return tr("No telemetry log analyzed yet.");
    }

    const QString identityText = _vegaDetected ? tr("VEGA ARIES identity confirmed from AUTOPILOT_VERSION.")
                                               : tr("VEGA ARIES identity not confirmed in this log.");

    const QString batteryText = batteryMeasured()
                                    ? tr("Battery voltage measured: %1 V minimum, %2 V maximum, %3 V last.")
                                          .arg(_batteryMinV, 0, 'f', 2)
                                          .arg(_batteryMaxV, 0, 'f', 2)
                                          .arg(_batteryLastV, 0, 'f', 2)
                                    : tr("Battery voltage not measured in this log.");

    const QString speedText =
        groundSpeedMeasured()
            ? tr("GNSS ground speed measured over %1 sample(s): max %2 m/s, average %3 m/s (calculated).")
                  .arg(_groundSpeedSampleCount)
                  .arg(_groundSpeedMaxMs, 0, 'f', 2)
                  .arg(groundSpeedAvgMs(), 0, 'f', 2)
            : tr("GNSS ground speed not measured: no valid fix sample in this log.");

    const QString altitudeText = altitudeMeasured()
                                     ? tr("Barometric AGL altitude measured: %1 m to %2 m (change %3 m, calculated).")
                                           .arg(_altitudeMinM, 0, 'f', 2)
                                           .arg(_altitudeMaxM, 0, 'f', 2)
                                           .arg(_altitudeMaxM - _altitudeMinM, 0, 'f', 2)
                                     : tr("Altitude not measured in this log.");

    return tr("%1: %2 MAVLink message(s) over %3 s, %4 HEARTBEAT, %5 SYS_STATUS, %6 GPS_RAW_INT, "
              "%7 STATUSTEXT, %8 GNSS fix transition(s), %9 communication gap(s) above %10 ms "
              "(total %11 s, longest %12 s). %13 %14 %15 %16")
        .arg(_fileName)
        .arg(_messageCount)
        .arg(durationS())
        .arg(_heartbeatCount)
        .arg(_sysStatusCount)
        .arg(_gnssCount)
        .arg(_statusTextCount)
        .arg(_gnssFixTransitions)
        .arg(_gapCount)
        .arg(GAP_THRESHOLD_MS)
        .arg(static_cast<double>(_totalGapMs) / 1000.0, 0, 'f', 1)
        .arg(static_cast<double>(_longestGapMs) / 1000.0, 0, 'f', 1)
        .arg(identityText, batteryText, speedText, altitudeText);
}

bool VEGATelemetryLogAnalyzer::analyzeFile(const QString& path)
{
    _resetResults();

    _fileName = QFileInfo(path).fileName();

    if (path.isEmpty()) {
        _errorString = tr("No telemetry log file selected.");
        emit analysisChanged();
        return false;
    }

    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        _errorString = tr("Unable to open %1: %2").arg(_fileName, file.errorString());
        emit analysisChanged();
        return false;
    }

    const uint8_t channel = _ensureMavlinkChannel();
    if (channel == LinkManager::invalidMavlinkChannel()) {
        _errorString = tr("No MAVLink parsing channel available for log analysis.");
        emit analysisChanged();
        return false;
    }
    mavlink_reset_channel_status(channel);

    quint64 previousTimestampUs = 0;
    bool havePrevious = false;

    while (!file.atEnd()) {
        const QByteArray rawTimestamp = file.read(kTimestampBytes);
        if (rawTimestamp.size() < kTimestampBytes) {
            // A log left behind by a crash can end mid-record; that is a known limitation, not a parse failure.
            _truncated = true;
            break;
        }

        const quint64 timestampUs = qFromBigEndian<quint64>(rawTimestamp.constData());

        mavlink_message_t message{};
        mavlink_status_t status{};
        bool messageComplete = false;
        char nextByte = 0;
        while (!messageComplete && file.getChar(&nextByte)) {
            messageComplete = mavlink_parse_char(channel, static_cast<uint8_t>(nextByte), &message, &status);
        }

        if (!messageComplete) {
            _truncated = true;
            break;
        }

        if (_messageCount == 0) {
            _firstTimestampUs = timestampUs;
        }

        if (havePrevious) {
            if (timestampUs >= previousTimestampUs) {
                _recordGap(_firstTimestampUs, previousTimestampUs, timestampUs);
            } else {
                _timestampsMonotonic = false;
            }
        }

        previousTimestampUs = timestampUs;
        havePrevious = true;
        _lastTimestampUs = timestampUs;
        ++_messageCount;

        _processMessage(message);
    }

    if (_messageCount == 0) {
        _errorString =
            tr("%1 contains no complete MAVLink message; it is not a supported telemetry log.").arg(_fileName);
        emit analysisChanged();
        return false;
    }

    if (_lastTimestampUs >= _firstTimestampUs) {
        _durationMs = static_cast<qint64>((_lastTimestampUs - _firstTimestampUs) / kMicrosecondsPerMillisecond);
    } else {
        _timestampsMonotonic = false;
        _durationMs = 0;
    }

    if (!_timestampsMonotonic) {
        _limitationText = tr("Log timestamps are not monotonic; gap and duration values are not reliable.");
    } else if (_truncated) {
        _limitationText = tr("The log ends with an incomplete record (it may not have been closed cleanly).");
    }

    if (_heartbeatCount == 0) {
        if (!_limitationText.isEmpty()) {
            _limitationText += QLatin1Char(' ');
        }
        _limitationText += tr("No HEARTBEAT was found; vehicle state cannot be established from this log.");
    }

    _analysisComplete = true;
    emit analysisChanged();
    return true;
}

void VEGATelemetryLogAnalyzer::_resetResults()
{
    _errorString.clear();
    _limitationText.clear();
    _lastStatusText.clear();
    _analysisComplete = false;
    _vegaDetected = false;
    _timestampsMonotonic = true;
    _truncated = false;

    _messageCount = 0;
    _heartbeatCount = 0;
    _sysStatusCount = 0;
    _gnssCount = 0;
    _statusTextCount = 0;
    _gnssFixTransitions = 0;
    _lastFixType = -1;

    _firstTimestampUs = 0;
    _lastTimestampUs = 0;
    _durationMs = 0;

    _batterySampleCount = 0;
    _batteryMinV = 0.0;
    _batteryMaxV = 0.0;
    _batteryLastV = 0.0;

    _groundSpeedSampleCount = 0;
    _groundSpeedSumMs = 0.0;
    _groundSpeedMaxMs = 0.0;

    _altitudeSampleCount = 0;
    _altitudeMinM = 0.0;
    _altitudeMaxM = 0.0;

    _gapCount = 0;
    _totalGapMs = 0;
    _longestGapMs = 0;
    _gaps.clear();
}

uint8_t VEGATelemetryLogAnalyzer::_ensureMavlinkChannel()
{
    if (_mavlinkChannel != LinkManager::invalidMavlinkChannel()) {
        return _mavlinkChannel;
    }

    LinkManager* const linkMgr = LinkManager::instance();
    if (!linkMgr) {
        return LinkManager::invalidMavlinkChannel();
    }

    _mavlinkChannel = linkMgr->allocateMavlinkChannel();
    return _mavlinkChannel;
}

void VEGATelemetryLogAnalyzer::_recordGap(quint64 firstTimestampUs, quint64 previousTimestampUs, quint64 timestampUs)
{
    if (timestampUs < previousTimestampUs) {
        return;
    }

    const qint64 gapUs = static_cast<qint64>(timestampUs - previousTimestampUs);
    const qint64 gapMs = gapUs / kMicrosecondsPerMillisecond;
    if (gapMs < GAP_THRESHOLD_MS) {
        return;
    }

    ++_gapCount;
    _totalGapMs += gapMs;
    _longestGapMs = qMax(_longestGapMs, gapMs);

    if (_gaps.size() >= MAX_GAP_ENTRIES) {
        return;
    }

    QVariantMap gap;
    gap.insert(QStringLiteral("offsetS"), static_cast<double>(previousTimestampUs - firstTimestampUs) / 1e6);
    gap.insert(QStringLiteral("durationS"), static_cast<double>(gapMs) / 1000.0);
    _gaps.append(gap);
}

void VEGATelemetryLogAnalyzer::_processMessage(const mavlink_message_t& message)
{
    switch (message.msgid) {
        case MAVLINK_MSG_ID_HEARTBEAT: {
            ++_heartbeatCount;
            break;
        }
        case MAVLINK_MSG_ID_AUTOPILOT_VERSION: {
            mavlink_autopilot_version_t version{};
            mavlink_msg_autopilot_version_decode(&message, &version);
            if (telemetryLogCustomVersion(version).startsWith(QLatin1String("ARIES"))) {
                _vegaDetected = true;
            }
            break;
        }
        case MAVLINK_MSG_ID_SYS_STATUS: {
            ++_sysStatusCount;
            mavlink_sys_status_t sys{};
            mavlink_msg_sys_status_decode(&message, &sys);
            const bool voltageValid = (sys.voltage_battery != UINT16_MAX) && (sys.voltage_battery >= 500U);
            if (voltageValid) {
                const double voltageV = static_cast<double>(sys.voltage_battery) / 1000.0;
                if (_batterySampleCount == 0) {
                    _batteryMinV = voltageV;
                    _batteryMaxV = voltageV;
                } else {
                    _batteryMinV = qMin(_batteryMinV, voltageV);
                    _batteryMaxV = qMax(_batteryMaxV, voltageV);
                }
                _batteryLastV = voltageV;
                ++_batterySampleCount;
            }
            break;
        }
        case MAVLINK_MSG_ID_GPS_RAW_INT: {
            ++_gnssCount;
            mavlink_gps_raw_int_t gps{};
            mavlink_msg_gps_raw_int_decode(&message, &gps);
            const int fixType = static_cast<int>(gps.fix_type);
            if ((_lastFixType >= 0) && (fixType != _lastFixType)) {
                ++_gnssFixTransitions;
            }
            _lastFixType = fixType;

            const bool fixValid = fixType >= GPS_FIX_TYPE_2D_FIX;
            if (fixValid && (gps.vel != UINT16_MAX)) {
                const double speedMs = static_cast<double>(gps.vel) / 100.0;
                if (std::isfinite(speedMs) && (speedMs >= 0.0)) {
                    ++_groundSpeedSampleCount;
                    _groundSpeedSumMs += speedMs;
                    _groundSpeedMaxMs = qMax(_groundSpeedMaxMs, speedMs);
                }
            }
            break;
        }
        case MAVLINK_MSG_ID_GLOBAL_POSITION_INT: {
            mavlink_global_position_int_t pos{};
            mavlink_msg_global_position_int_decode(&message, &pos);
            const double aglM = static_cast<double>(pos.relative_alt) / 1000.0;
            if (std::isfinite(aglM)) {
                if (_altitudeSampleCount == 0) {
                    _altitudeMinM = aglM;
                    _altitudeMaxM = aglM;
                } else {
                    _altitudeMinM = qMin(_altitudeMinM, aglM);
                    _altitudeMaxM = qMax(_altitudeMaxM, aglM);
                }
                ++_altitudeSampleCount;
            }
            break;
        }
        case MAVLINK_MSG_ID_STATUSTEXT: {
            ++_statusTextCount;
            mavlink_statustext_t status{};
            mavlink_msg_statustext_decode(&message, &status);
            _lastStatusText = telemetryLogStatusText(status);
            break;
        }
        default:
            break;
    }
}
