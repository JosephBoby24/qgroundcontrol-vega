#pragma once

#include <QtCore/QDateTime>
#include <QtCore/QHash>
#include <QtCore/QLoggingCategory>
#include <QtCore/QObject>
#include <QtCore/QPointer>
#include <QtCore/QString>
#include <QtCore/QTimer>
#include <QtCore/QVariantList>
#include <QtQmlIntegration/QtQmlIntegration>

class VEGATelemetryModel;

Q_DECLARE_LOGGING_CATEGORY(VEGADiagnosticsModelLog)

/// \brief Categorized vehicle diagnostics and a bounded session event timeline for VEGA ARIES.
///
/// Every diagnostic is derived from VEGATelemetryModel state and classifies its evidence as
/// firmware-reported, telemetry unavailable, measurement invalid or inspection required. Missing
/// telemetry never becomes a hardware-fault claim.
class VEGADiagnosticsModel : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("")

    Q_PROPERTY(QVariantList diagnostics READ diagnostics NOTIFY diagnosticsChanged)
    Q_PROPERTY(int diagnosticCount READ diagnosticCount NOTIFY diagnosticsChanged)
    Q_PROPERTY(int errorCount READ errorCount NOTIFY diagnosticsChanged)
    Q_PROPERTY(int warningCount READ warningCount NOTIFY diagnosticsChanged)
    Q_PROPERTY(int infoCount READ infoCount NOTIFY diagnosticsChanged)
    Q_PROPERTY(int overallSeverity READ overallSeverity NOTIFY diagnosticsChanged)
    Q_PROPERTY(QString overallStatusLabel READ overallStatusLabel NOTIFY diagnosticsChanged)
    Q_PROPERTY(QString overallStatusDetail READ overallStatusDetail NOTIFY diagnosticsChanged)
    Q_PROPERTY(QVariantList events READ events NOTIFY eventsChanged)
    Q_PROPERTY(int eventCount READ eventCount NOTIFY eventsChanged)

public:
    enum class Severity
    {
        Info = 0,
        Warning,
        Error,
    };
    Q_ENUM(Severity)

    static constexpr int MAX_EVENT_ENTRIES = 200;

    explicit VEGADiagnosticsModel(VEGATelemetryModel* telemetry, QObject* parent = nullptr);
    ~VEGADiagnosticsModel() override;

    Q_INVOKABLE void clearEvents();
    Q_INVOKABLE static QString severityLabel(Severity severity);

    [[nodiscard]] QVariantList diagnostics() const { return _diagnostics; }

    [[nodiscard]] int diagnosticCount() const { return static_cast<int>(_diagnostics.size()); }

    [[nodiscard]] int errorCount() const;
    [[nodiscard]] int warningCount() const;
    [[nodiscard]] int infoCount() const;
    [[nodiscard]] int overallSeverity() const;
    [[nodiscard]] QString overallStatusLabel() const;
    [[nodiscard]] QString overallStatusDetail() const;

    [[nodiscard]] QVariantList events() const { return _events; }

    [[nodiscard]] int eventCount() const { return static_cast<int>(_events.size()); }

signals:
    void diagnosticsChanged();
    void eventsChanged();

private slots:
    void _onEvaluateTick();
    void _onHealthLogChanged();
    void _onCommandHistoryChanged();
    void _onMissionStatusChanged();
    void _onTlogSettingsChanged();

private:
    struct DiagnosticEntry
    {
        QString id;
        QString category;
        Severity severity = Severity::Info;
        QString status;
        QString description;
        QString classification;
        QString timestamp;
    };

    void _evaluate();
    void _setDiagnostic(const QString& id, Severity severity, const QString& status, const QString& description,
                        const QString& classification);
    void _recordEvent(const QString& key, const QString& category, Severity severity, const QString& description);
    void _trackStateTransitions();
    void _rebuildVariantList();

    QPointer<VEGATelemetryModel> _telemetry;
    QTimer _evaluateTimer;

    QHash<QString, DiagnosticEntry> _entries;
    QVariantList _diagnostics;
    QVariantList _events;
    bool _dirty = false;

    bool _prevLinkActive = false;
    bool _prevStale = false;
    bool _prevGnssDetected = false;
    bool _prevGnssFix = false;
    int _prevPowerSeverity = -1;
    bool _prevRecordingActive = false;
    bool _recordingStateKnown = false;
    QString _prevMissionStatus;
    QString _lastHealthLogKey;
    QString _lastCommandKey;
    QString _lastEventKey;
};
