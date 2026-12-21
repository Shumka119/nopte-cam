#include "AudioLevelMonitor.h"

#include <QAudioSource>
#include <QIODevice>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstring>

AudioLevelMonitor::AudioLevelMonitor(QObject *parent) : QObject(parent) {
    m_decayTimer.setInterval(60);
    connect(&m_decayTimer, &QTimer::timeout, this, &AudioLevelMonitor::decayLevel);
}

AudioLevelMonitor::~AudioLevelMonitor() {
    stopMonitor();
}

QAudioDevice AudioLevelMonitor::device() const {
    return m_device;
}

void AudioLevelMonitor::setDevice(const QAudioDevice &device) {
    if (m_device == device) {
        return;
    }
    m_device = device;
    emit deviceChanged();
    if (m_active) {
        restart();
    }
}

bool AudioLevelMonitor::isActive() const {
    return m_active;
}

void AudioLevelMonitor::setActive(bool active) {
    if (m_active == active) {
        return;
    }
    m_active = active;
    emit activeChanged();
    if (m_active) {
        startMonitor();
    } else {
        stopMonitor();
    }
}

qreal AudioLevelMonitor::level() const {
    return m_level;
}

void AudioLevelMonitor::setLevel(qreal value) {
    const qreal clamped = std::clamp(value, 0.0, 1.0);
    if (std::abs(m_level - clamped) < 0.005) {
        return;
    }
    m_level = clamped;
    emit levelChanged();
}

void AudioLevelMonitor::restart() {
    stopMonitor();
    if (m_active) {
        startMonitor();
    }
}

void AudioLevelMonitor::startMonitor() {
    if (m_device.isNull()) {
        setLevel(0.0);
        return;
    }

    QAudioFormat format;
    format.setSampleRate(16000);
    format.setChannelCount(1);
    format.setSampleFormat(QAudioFormat::Int16);

    if (!m_device.isFormatSupported(format)) {
        format = m_device.preferredFormat();
    }
    if (!format.isValid()) {
        setLevel(0.0);
        return;
    }

    m_format = format;
    m_source = new QAudioSource(m_device, m_format, this);
    m_ioDevice = m_source->start();
    if (!m_ioDevice) {
        stopMonitor();
        return;
    }

    connect(m_ioDevice, &QIODevice::readyRead, this, &AudioLevelMonitor::processAudio);
    m_decayTimer.start();
}

void AudioLevelMonitor::stopMonitor() {
    m_decayTimer.stop();
    if (m_ioDevice) {
        m_ioDevice->disconnect(this);
        m_ioDevice = nullptr;
    }
    if (m_source) {
        m_source->stop();
        m_source->deleteLater();
        m_source = nullptr;
    }
    if (m_level > 0.0) {
        m_level = 0.0;
        emit levelChanged();
    }
}

void AudioLevelMonitor::processAudio() {
    if (!m_ioDevice) {
        return;
    }

    const QByteArray data = m_ioDevice->readAll();
    if (data.isEmpty()) {
        return;
    }

    const qreal rms = calculateRms(data);
    const qreal normalized = rms > 1e-6
        ? std::clamp((20.0 * std::log10(rms) + 50.0) / 50.0, 0.0, 1.0)
        : 0.0;

    const qreal smoothed = normalized > m_level
        ? m_level * 0.3 + normalized * 0.7
        : m_level * 0.8 + normalized * 0.2;

    setLevel(smoothed);
}

void AudioLevelMonitor::decayLevel() {
    if (m_level < 0.01) {
        if (m_level != 0.0) {
            m_level = 0.0;
            emit levelChanged();
        }
        return;
    }
    setLevel(m_level * 0.82);
}

qreal AudioLevelMonitor::calculateRms(const QByteArray &data) const {
    const int bytesPerSample = m_format.bytesPerSample();
    if (bytesPerSample <= 0) {
        return 0.0;
    }

    const int sampleCount = static_cast<int>(data.size()) / bytesPerSample;
    if (sampleCount <= 0) {
        return 0.0;
    }

    double sumSquares = 0.0;
    const char *raw = data.constData();

    switch (m_format.sampleFormat()) {
    case QAudioFormat::UInt8: {
        const auto *samples = reinterpret_cast<const uint8_t *>(raw);
        for (int i = 0; i < sampleCount; ++i) {
            const double sample = (static_cast<double>(samples[i]) - 128.0) / 128.0;
            sumSquares += sample * sample;
        }
        break;
    }
    case QAudioFormat::Int16: {
        for (int i = 0; i < sampleCount; ++i) {
            int16_t value = 0;
            std::memcpy(&value, raw + i * sizeof(int16_t), sizeof(int16_t));
            const double sample = static_cast<double>(value) / 32768.0;
            sumSquares += sample * sample;
        }
        break;
    }
    case QAudioFormat::Int32: {
        for (int i = 0; i < sampleCount; ++i) {
            int32_t value = 0;
            std::memcpy(&value, raw + i * sizeof(int32_t), sizeof(int32_t));
            const double sample = static_cast<double>(value) / 2147483648.0;
            sumSquares += sample * sample;
        }
        break;
    }
    case QAudioFormat::Float: {
        for (int i = 0; i < sampleCount; ++i) {
            float value = 0.0f;
            std::memcpy(&value, raw + i * sizeof(float), sizeof(float));
            const double sample = std::clamp(static_cast<double>(value), -1.0, 1.0);
            sumSquares += sample * sample;
        }
        break;
    }
    default:
        return 0.0;
    }

    return std::sqrt(sumSquares / static_cast<double>(sampleCount));
}
