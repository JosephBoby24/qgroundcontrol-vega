#pragma once

#include <QtCore/QLoggingCategory>
#include <QtCore/QObject>
#include <QtCore/QString>
#include <QtCore/QVariantList>
#include <QtQmlIntegration/QtQmlIntegration>

#include "MAVLinkMessageType.h"

Q_DECLARE_LOGGING_CATEGORY(VEGATelemetryLogAnalyzerLog)

/// \brief Offline summary analysis of an existing QGC MAVLink `.tlog` for VEGA ARIES.
///
/// Reads the native QGC telemetry log format (big-endian microsecond timestamp followed by one
/// serialized MAVLink packet) on a dedicated MAVLink channel. No recording or replay path is
/// duplicated; unsupported, foreign or truncated logs are reported as such instead of guessed.
class VEGATelemetryLogAnalyzer : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")

    Q_PROPERTY(QString fileName READ fileName NOTIFY analysisChanged)
    Q_PROPERTY(bool analysisComplete READ analysisComplete NOTIFY analysisChanged)
    Q_PROPERTY(QString errorString READ errorString NOTIFY analysisChanged)
    Q_PROPERTY(QString limitationText READ limitationText NOTIFY analysisChanged)
    Q_PROPERTY(bool vegaDetected READ vegaDetected NOTIFY analysisChanged)
    Q_PROPERTY(int messageCount READ messageCount NOTIFY analysisChanged)
    Q_PROPERTY(int heartbeatCount READ heartbeatCount NOTIFY analysisChanged)
    Q_PROPERTY(int sysStatusCount READ sysStatusCount NOTIFY analysisChanged)
    Q_PROPERTY(int gnssCount READ gnssCount NOTIFY analysisChanged)
    Q_PROPERTY(int statusTextCount READ statusTextCount NOTIFY analysisChanged)
    Q_PROPERTY(qint64 durationS READ durationS NOTIFY analysisChanged)
    Q_PROPERTY(bool timestampsMonotonic READ timestampsMonotonic NOTIFY analysisChanged)
    Q_PROPERTY(bool truncated READ truncated NOTIFY analysisChanged)
    Q_PROPERTY(bool batteryMeasured READ batteryMeasured NOTIFY analysisChanged)
    Q_PROPERTY(double batteryMinV READ batteryMinV NOTIFY analysisChanged)
    Q_PROPERTY(double batteryMaxV READ batteryMaxV NOTIFY analysisChanged)
    Q_PROPERTY(double batteryLastV READ batteryLastV NOTIFY analysisChanged)
    Q_PROPERTY(bool groundSpeedMeasured READ groundSpeedMeasured NOTIFY analysisChanged)
    Q_PROPERTY(double groundSpeedMaxMs READ groundSpeedMaxMs NOTIFY analysisChanged)
    Q_PROPERTY(double groundSpeedAvgMs READ groundSpeedAvgMs NOTIFY analysisChanged)
    Q_PROPERTY(int groundSpeedSampleCount READ groundSpeedSampleCount NOTIFY analysisChanged)
    Q_PROPERTY(bool altitudeMeasured READ altitudeMeasured NOTIFY analysisChanged)
    Q_PROPERTY(double altitudeMinM READ altitudeMinM NOTIFY analysisChanged)
    Q_PROPERTY(double altitudeMaxM READ altitudeMaxM NOTIFY analysisChanged)
    Q_PROPERTY(int gnssFixTransitions READ gnssFixTransitions NOTIFY analysisChanged)
    Q_PROPERTY(int gapCount READ gapCount NOTIFY analysisChanged)
    Q_PROPERTY(qint64 totalGapMs READ totalGapMs NOTIFY analysisChanged)
    Q_PROPERTY(qint64 longestGapMs READ longestGapMs NOTIFY analysisChanged)
    Q_PROPERTY(QVariantList gaps READ gaps NOTIFY analysisChanged)
    Q_PROPERTY(QString lastStatusText READ lastStatusText NOTIFY analysisChanged)
    Q_PROPERTY(QString summaryText READ summaryText NOTIFY analysisChanged)

public:
    static constexpr qint64 GAP_THRESHOLD_MS = 1500;
    static constexpr int MAX_GAP_ENTRIES = 100;

    explicit VEGATelemetryLogAnalyzer(QObject* parent = nullptr);
    ~VEGATelemetryLogAnalyzer() override;

    Q_INVOKABLE bool analyzeFile(const QString& path);
    Q_INVOKABLE void clear();
    Q_INVOKABLE QString defaultLogDirectory() const;

    [[nodiscard]] QString fileName() const { return _fileName; }

    [[nodiscard]] bool analysisComplete() const { return _analysisComplete; }

    [[nodiscard]] QString errorString() const { return _errorString; }

    [[nodiscard]] QString limitationText() const { return _limitationText; }

    [[nodiscard]] bool vegaDetected() const { return _vegaDetected; }

    [[nodiscard]] int messageCount() const { return _messageCount; }

    [[nodiscard]] int heartbeatCount() const { return _heartbeatCount; }

    [[nodiscard]] int sysStatusCount() const { return _sysStatusCount; }

    [[nodiscard]] int gnssCount() const { return _gnssCount; }

    [[nodiscard]] int statusTextCount() const { return _statusTextCount; }

    [[nodiscard]] qint64 durationS() const { return _durationMs / 1000; }

    [[nodiscard]] bool timestampsMonotonic() const { return _timestampsMonotonic; }

    [[nodiscard]] bool truncated() const { return _truncated; }

    [[nodiscard]] bool batteryMeasured() const { return _batterySampleCount > 0; }

    [[nodiscard]] double batteryMinV() const { return _batteryMinV; }

    [[nodiscard]] double batteryMaxV() const { return _batteryMaxV; }

    [[nodiscard]] double batteryLastV() const { return _batteryLastV; }

    [[nodiscard]] bool groundSpeedMeasured() const { return _groundSpeedSampleCount > 0; }

    [[nodiscard]] double groundSpeedMaxMs() const { return _groundSpeedMaxMs; }

    [[nodiscard]] double groundSpeedAvgMs() const;

    [[nodiscard]] int groundSpeedSampleCount() const { return _groundSpeedSampleCount; }

    [[nodiscard]] bool altitudeMeasured() const { return _altitudeSampleCount > 0; }

    [[nodiscard]] double altitudeMinM() const { return _altitudeMinM; }

    [[nodiscard]] double altitudeMaxM() const { return _altitudeMaxM; }

    [[nodiscard]] int gnssFixTransitions() const { return _gnssFixTransitions; }

    [[nodiscard]] int gapCount() const { return _gapCount; }

    [[nodiscard]] qint64 totalGapMs() const { return _totalGapMs; }

    [[nodiscard]] qint64 longestGapMs() const { return _longestGapMs; }

    [[nodiscard]] QVariantList gaps() const { return _gaps; }

    [[nodiscard]] QString lastStatusText() const { return _lastStatusText; }

    [[nodiscard]] QString summaryText() const;

signals:
    void analysisChanged();

private:
    void _resetResults();
    uint8_t _ensureMavlinkChannel();
    void _recordGap(quint64 firstTimestampUs, quint64 previousTimestampUs, quint64 timestampUs);
    void _processMessage(const mavlink_message_t& message);

    uint8_t _mavlinkChannel = 0xFF;
    QString _fileName;
    QString _errorString;
    QString _limitationText;
    QString _lastStatusText;
    bool _analysisComplete = false;
    bool _vegaDetected = false;
    bool _timestampsMonotonic = true;
    bool _truncated = false;

    int _messageCount = 0;
    int _heartbeatCount = 0;
    int _sysStatusCount = 0;
    int _gnssCount = 0;
    int _statusTextCount = 0;
    int _gnssFixTransitions = 0;
    int _lastFixType = -1;

    quint64 _firstTimestampUs = 0;
    quint64 _lastTimestampUs = 0;
    qint64 _durationMs = 0;

    int _batterySampleCount = 0;
    double _batteryMinV = 0.0;
    double _batteryMaxV = 0.0;
    double _batteryLastV = 0.0;

    int _groundSpeedSampleCount = 0;
    double _groundSpeedSumMs = 0.0;
    double _groundSpeedMaxMs = 0.0;

    int _altitudeSampleCount = 0;
    double _altitudeMinM = 0.0;
    double _altitudeMaxM = 0.0;

    int _gapCount = 0;
    qint64 _totalGapMs = 0;
    qint64 _longestGapMs = 0;
    QVariantList _gaps;
};
