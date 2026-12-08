#pragma once

#include <QtCore/QDateTime>
#include <QtCore/QElapsedTimer>
#include <QtCore/QLoggingCategory>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QTimer>
#include <QtQmlIntegration/QtQmlIntegration>

class VEGATelemetryModel;

Q_DECLARE_LOGGING_CATEGORY(VEGASessionAnalyticsLog)

/// \brief Session analytics for VEGA ARIES derived exclusively from VEGATelemetryModel.
///
/// Samples the live telemetry model once per second while the link is active and the stream is fresh.
/// Invalid or stale measurements never contribute to a statistic. Calculated values are reported
/// alongside the measurement they derive from, and unavailable fields are never synthesized.
class VEGASessionAnalytics : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")

    Q_PROPERTY(bool sessionActive READ sessionActive NOTIFY analyticsChanged)
    Q_PROPERTY(QString sessionStartTime READ sessionStartTime NOTIFY analyticsChanged)
    Q_PROPERTY(qint64 sessionDurationS READ sessionDurationS NOTIFY analyticsChanged)
    Q_PROPERTY(int sampleCount READ sampleCount NOTIFY analyticsChanged)
    Q_PROPERTY(int freshSampleCount READ freshSampleCount NOTIFY analyticsChanged)
    Q_PROPERTY(double availabilityPct READ availabilityPct NOTIFY analyticsChanged)
    Q_PROPERTY(int stalePeriodCount READ stalePeriodCount NOTIFY analyticsChanged)
    Q_PROPERTY(qint64 totalStaleMs READ totalStaleMs NOTIFY analyticsChanged)
    Q_PROPERTY(qint64 longestStaleMs READ longestStaleMs NOTIFY analyticsChanged)
    Q_PROPERTY(int groundSpeedSampleCount READ groundSpeedSampleCount NOTIFY analyticsChanged)
    Q_PROPERTY(bool groundSpeedMeasured READ groundSpeedMeasured NOTIFY analyticsChanged)
    Q_PROPERTY(double groundSpeedMaxMs READ groundSpeedMaxMs NOTIFY analyticsChanged)
    Q_PROPERTY(double groundSpeedAvgMs READ groundSpeedAvgMs NOTIFY analyticsChanged)
    Q_PROPERTY(int altitudeSampleCount READ altitudeSampleCount NOTIFY analyticsChanged)
    Q_PROPERTY(bool altitudeMeasured READ altitudeMeasured NOTIFY analyticsChanged)
    Q_PROPERTY(double altitudeMinM READ altitudeMinM NOTIFY analyticsChanged)
    Q_PROPERTY(double altitudeMaxM READ altitudeMaxM NOTIFY analyticsChanged)
    Q_PROPERTY(double altitudeDeltaM READ altitudeDeltaM NOTIFY analyticsChanged)
    Q_PROPERTY(QString altitudeSourceLabel READ altitudeSourceLabel NOTIFY analyticsChanged)
    Q_PROPERTY(QString summaryText READ summaryText NOTIFY analyticsChanged)

public:
    static constexpr int SAMPLE_INTERVAL_MS = 1000;

    explicit VEGASessionAnalytics(VEGATelemetryModel* telemetry, QObject* parent = nullptr);
    ~VEGASessionAnalytics() override;

    Q_INVOKABLE void resetSession();
    Q_INVOKABLE void sampleNow();

    [[nodiscard]] bool sessionActive() const { return _sessionActive; }

    [[nodiscard]] QString sessionStartTime() const { return _sessionStartTime; }

    [[nodiscard]] qint64 sessionDurationS() const { return _sessionDurationMs / 1000; }

    [[nodiscard]] int sampleCount() const { return _sampleCount; }

    [[nodiscard]] int freshSampleCount() const { return _freshSampleCount; }

    [[nodiscard]] double availabilityPct() const;

    [[nodiscard]] int stalePeriodCount() const { return _stalePeriodCount; }

    [[nodiscard]] qint64 totalStaleMs() const { return _totalStaleMs; }

    [[nodiscard]] qint64 longestStaleMs() const { return _longestStaleMs; }

    [[nodiscard]] int groundSpeedSampleCount() const { return _groundSpeedSampleCount; }

    [[nodiscard]] bool groundSpeedMeasured() const { return _groundSpeedSampleCount > 0; }

    [[nodiscard]] double groundSpeedMaxMs() const { return _groundSpeedMaxMs; }

    [[nodiscard]] double groundSpeedAvgMs() const;

    [[nodiscard]] int altitudeSampleCount() const { return _altitudeSampleCount; }

    [[nodiscard]] bool altitudeMeasured() const { return _altitudeSampleCount > 0; }

    [[nodiscard]] double altitudeMinM() const { return _altitudeMinM; }

    [[nodiscard]] double altitudeMaxM() const { return _altitudeMaxM; }

    [[nodiscard]] double altitudeDeltaM() const;
    [[nodiscard]] QString altitudeSourceLabel() const;
    [[nodiscard]] QString summaryText() const;

signals:
    void analyticsChanged();

private slots:
    void _onSampleTick();

private:
    enum class AltitudeSource
    {
        None = 0,
        GnssMsl,
        BarometricAgl,
    };

    void _startSession();
    void _stopSession();
    void _takeSample();
    void _resetAccumulators();

    QPointer<VEGATelemetryModel> _telemetry;
    QTimer _sampleTimer;
    QElapsedTimer _sessionTimer;

    bool _sessionActive = false;
    QString _sessionStartTime;
    qint64 _sessionDurationMs = 0;

    int _sampleCount = 0;
    int _freshSampleCount = 0;

    bool _staleOpen = false;
    qint64 _staleStartMs = 0;
    int _stalePeriodCount = 0;
    qint64 _totalStaleMs = 0;
    qint64 _longestStaleMs = 0;

    int _groundSpeedSampleCount = 0;
    double _groundSpeedSumMs = 0.0;
    double _groundSpeedMaxMs = 0.0;

    AltitudeSource _altitudeSource = AltitudeSource::None;
    int _altitudeSampleCount = 0;
    double _altitudeFirstM = 0.0;
    double _altitudeMinM = 0.0;
    double _altitudeMaxM = 0.0;
};
