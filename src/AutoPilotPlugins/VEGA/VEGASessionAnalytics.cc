#include "VEGASessionAnalytics.h"

#include <cmath>

#include "QGCLoggingCategory.h"
#include "VEGATelemetryModel.h"

QGC_LOGGING_CATEGORY(VEGASessionAnalyticsLog, "AutoPilotPlugins.VEGA.VEGASessionAnalytics")

VEGASessionAnalytics::VEGASessionAnalytics(VEGATelemetryModel* telemetry, QObject* parent)
    : QObject(parent)
    , _telemetry(telemetry)
{
    if (!_telemetry) {
        qCWarning(VEGASessionAnalyticsLog) << "Constructed with null telemetry model";
        return;
    }

    _sampleTimer.setInterval(SAMPLE_INTERVAL_MS);
    connect(&_sampleTimer, &QTimer::timeout, this, &VEGASessionAnalytics::_onSampleTick);
    _sampleTimer.start();

    connect(_telemetry, &VEGATelemetryModel::telemetryChanged, this, [this]() {
        if (!_sessionActive && _telemetry && _telemetry->linkActive()) {
            _startSession();
        }
    });
}

VEGASessionAnalytics::~VEGASessionAnalytics() = default;

void VEGASessionAnalytics::resetSession()
{
    _sessionActive = false;
    _sessionTimer.invalidate();
    _sessionStartTime.clear();
    _resetAccumulators();

    if (_telemetry && _telemetry->linkActive()) {
        _startSession();
        return;
    }

    emit analyticsChanged();
}

void VEGASessionAnalytics::sampleNow()
{
    _onSampleTick();
}

double VEGASessionAnalytics::availabilityPct() const
{
    if (!_sessionActive) {
        return 0.0;
    }

    if (_sessionDurationMs <= 0) {
        return _staleOpen ? 0.0 : 100.0;
    }

    const qint64 staleMs = _totalStaleMs + (_staleOpen ? (_sessionDurationMs - _staleStartMs) : 0);
    const double availablePct = (100.0 * static_cast<double>(_sessionDurationMs - qMin(staleMs, _sessionDurationMs))) /
                                static_cast<double>(_sessionDurationMs);
    return qBound(0.0, availablePct, 100.0);
}

double VEGASessionAnalytics::groundSpeedAvgMs() const
{
    if (_groundSpeedSampleCount <= 0) {
        return 0.0;
    }

    return _groundSpeedSumMs / static_cast<double>(_groundSpeedSampleCount);
}

double VEGASessionAnalytics::altitudeDeltaM() const
{
    if (_altitudeSampleCount <= 0) {
        return 0.0;
    }

    return _altitudeMaxM - _altitudeMinM;
}

QString VEGASessionAnalytics::altitudeSourceLabel() const
{
    switch (_altitudeSource) {
        case AltitudeSource::GnssMsl:
            return tr("GNSS MSL altitude (GPS_RAW_INT / GLOBAL_POSITION_INT)");
        case AltitudeSource::BarometricAgl:
            return tr("Barometric AGL (GLOBAL_POSITION_INT.relative_alt)");
        case AltitudeSource::None:
        default:
            return tr("Unavailable");
    }
}

QString VEGASessionAnalytics::summaryText() const
{
    if (!_telemetry) {
        return tr("Session analytics unavailable: no telemetry model.");
    }

    if (!_sessionActive) {
        return tr("Session analytics idle: no active vehicle link.");
    }

    const QString speedText =
        groundSpeedMeasured()
            ? tr("GNSS ground speed measured over %1 sample(s): max %2 m/s, average %3 m/s (calculated).")
                  .arg(_groundSpeedSampleCount)
                  .arg(_groundSpeedMaxMs, 0, 'f', 2)
                  .arg(groundSpeedAvgMs(), 0, 'f', 2)
            : tr("GNSS ground speed not measured: no valid fix with GPS_RAW_INT.vel.");

    const QString altitudeText =
        altitudeMeasured()
            ? tr("Altitude measured from %1 over %2 sample(s): min %3 m, max %4 m, change %5 m (calculated).")
                  .arg(altitudeSourceLabel())
                  .arg(_altitudeSampleCount)
                  .arg(_altitudeMinM, 0, 'f', 2)
                  .arg(_altitudeMaxM, 0, 'f', 2)
                  .arg(altitudeDeltaM(), 0, 'f', 2)
            : tr("Altitude not measured: neither a valid GNSS fix nor barometric AGL telemetry was received.");

    return tr("Session started %1, duration %2 s. Telemetry availability %3% (%4 of %5 samples fresh, "
              "%6 stale period(s), %7 s stale in total). %8 %9 Airspeed is unavailable: VFR_HUD is not emitted "
              "by VEGA firmware.")
        .arg(_sessionStartTime)
        .arg(sessionDurationS())
        .arg(availabilityPct(), 0, 'f', 1)
        .arg(_freshSampleCount)
        .arg(_sampleCount)
        .arg(_stalePeriodCount)
        .arg(static_cast<double>(_totalStaleMs) / 1000.0, 0, 'f', 1)
        .arg(speedText)
        .arg(altitudeText);
}

void VEGASessionAnalytics::_onSampleTick()
{
    if (!_telemetry) {
        return;
    }

    if (!_telemetry->linkActive()) {
        if (_sessionActive) {
            _stopSession();
        }
        return;
    }

    if (!_sessionActive) {
        _startSession();
    }

    _takeSample();
}

void VEGASessionAnalytics::_startSession()
{
    _sessionTimer.start();
    _sessionActive = true;
    _sessionStartTime = QDateTime::currentDateTime().toString(QStringLiteral("HH:mm:ss"));
    _resetAccumulators();
    emit analyticsChanged();
}

void VEGASessionAnalytics::_stopSession()
{
    _sessionDurationMs = _sessionTimer.isValid() ? _sessionTimer.elapsed() : _sessionDurationMs;

    if (_staleOpen) {
        const qint64 staleMs = qMax<qint64>(0, _sessionDurationMs - _staleStartMs);
        _totalStaleMs += staleMs;
        _longestStaleMs = qMax(_longestStaleMs, staleMs);
        _staleOpen = false;
    }

    _sessionActive = false;
    emit analyticsChanged();
}

void VEGASessionAnalytics::_takeSample()
{
    _sessionDurationMs = _sessionTimer.elapsed();
    ++_sampleCount;

    if (_telemetry->telemetryStale()) {
        if (!_staleOpen) {
            _staleOpen = true;
            _staleStartMs = _sessionDurationMs;
            ++_stalePeriodCount;
        }
        emit analyticsChanged();
        return;
    }

    if (_staleOpen) {
        const qint64 staleMs = _sessionDurationMs - _staleStartMs;
        _totalStaleMs += staleMs;
        _longestStaleMs = qMax(_longestStaleMs, staleMs);
        _staleOpen = false;
    }

    ++_freshSampleCount;

    if (_telemetry->groundSpeedValid()) {
        const double speedMs = _telemetry->groundSpeedMs();
        if (std::isfinite(speedMs) && (speedMs >= 0.0)) {
            ++_groundSpeedSampleCount;
            _groundSpeedSumMs += speedMs;
            _groundSpeedMaxMs = qMax(_groundSpeedMaxMs, speedMs);
        }
    }

    AltitudeSource nextSource = AltitudeSource::None;
    double nextAltitudeM = 0.0;
    if (_telemetry->absAltValid()) {
        nextSource = AltitudeSource::GnssMsl;
        nextAltitudeM = _telemetry->absAltM();
    } else if (_telemetry->relativeAltValid()) {
        nextSource = AltitudeSource::BarometricAgl;
        nextAltitudeM = _telemetry->relativeAltM();
    }

    if ((nextSource != AltitudeSource::None) && std::isfinite(nextAltitudeM)) {
        if (nextSource != _altitudeSource) {
            // Mixing MSL and AGL in one range would fabricate a climb, so a source change restarts the range.
            _altitudeSource = nextSource;
            _altitudeSampleCount = 0;
            _altitudeFirstM = nextAltitudeM;
            _altitudeMinM = nextAltitudeM;
            _altitudeMaxM = nextAltitudeM;
        }

        ++_altitudeSampleCount;
        _altitudeMinM = qMin(_altitudeMinM, nextAltitudeM);
        _altitudeMaxM = qMax(_altitudeMaxM, nextAltitudeM);
    }

    emit analyticsChanged();
}

void VEGASessionAnalytics::_resetAccumulators()
{
    _sessionDurationMs = 0;
    _sampleCount = 0;
    _freshSampleCount = 0;

    _staleOpen = false;
    _staleStartMs = 0;
    _stalePeriodCount = 0;
    _totalStaleMs = 0;
    _longestStaleMs = 0;

    _groundSpeedSampleCount = 0;
    _groundSpeedSumMs = 0.0;
    _groundSpeedMaxMs = 0.0;

    _altitudeSource = AltitudeSource::None;
    _altitudeSampleCount = 0;
    _altitudeFirstM = 0.0;
    _altitudeMinM = 0.0;
    _altitudeMaxM = 0.0;
}
