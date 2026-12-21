#pragma once

#include <QAudioDevice>
#include <QAudioFormat>
#include <QObject>
#include <QPointer>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

class QAudioSource;
class QIODevice;

class AudioLevelMonitor : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QAudioDevice device READ device WRITE setDevice NOTIFY deviceChanged)
    Q_PROPERTY(bool active READ isActive WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(qreal level READ level NOTIFY levelChanged)

public:
    explicit AudioLevelMonitor(QObject *parent = nullptr);
    ~AudioLevelMonitor() override;

    QAudioDevice device() const;
    void setDevice(const QAudioDevice &device);

    bool isActive() const;
    void setActive(bool active);

    qreal level() const;

signals:
    void deviceChanged();
    void activeChanged();
    void levelChanged();

private:
    QAudioDevice m_device;
    QAudioFormat m_format;
    bool m_active = false;
    qreal m_level = 0.0;
    QPointer<QAudioSource> m_source;
    QPointer<QIODevice> m_ioDevice;
    QTimer m_decayTimer;

    void restart();
    void startMonitor();
    void stopMonitor();
    void processAudio();
    void decayLevel();
    void setLevel(qreal value);
    qreal calculateRms(const QByteArray &data) const;
};
