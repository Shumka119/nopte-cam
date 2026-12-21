#include "StorageHelper.h"

#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QStandardPaths>

StorageHelper::StorageHelper(QObject *parent) : QObject(parent) {}

QString StorageHelper::defaultPhotosDir() const {
    return QStandardPaths::writableLocation(QStandardPaths::PicturesLocation);
}

QString StorageHelper::defaultVideosDir() const {
    return QStandardPaths::writableLocation(QStandardPaths::MoviesLocation);
}

QString StorageHelper::toLocalPath(const QUrl &url) const {
    if (url.isLocalFile()) {
        return QDir::cleanPath(url.toLocalFile());
    }
    return QDir::cleanPath(url.toString());
}

QUrl StorageHelper::toFileUrl(const QString &path) const {
    if (path.trimmed().isEmpty()) {
        return {};
    }
    return QUrl::fromLocalFile(QDir::cleanPath(path));
}

QString StorageHelper::resolveDir(const QString &customDir, const QString &fallbackDir) const {
    const QString trimmed = customDir.trimmed();
    QString target = trimmed.isEmpty() ? fallbackDir : QDir::cleanPath(trimmed);
    if (target.isEmpty()) {
        target = QDir::homePath();
    }

    QDir dir(target);
    if (!dir.exists() && !dir.mkpath(QStringLiteral("."))) {
        target = fallbackDir;
        QDir fallback(target);
        if (!fallback.exists()) {
            fallback.mkpath(QStringLiteral("."));
        }
    }
    return QDir::cleanPath(target);
}

QString StorageHelper::resolvePhotosDir(const QString &customDir) const {
    return resolveDir(customDir, defaultPhotosDir());
}

QString StorageHelper::resolveVideosDir(const QString &customDir) const {
    return resolveDir(customDir, defaultVideosDir());
}

QString StorageHelper::makeTimestamp() {
    const QString stamp = QDateTime::currentDateTime().toString(QStringLiteral("yyyyMMdd_HHmmss"));
    if (stamp == m_lastSecond) {
        m_sequence += 1;
        return QStringLiteral("%1_%2").arg(stamp).arg(m_sequence);
    }
    m_lastSecond = stamp;
    m_sequence = 0;
    return stamp;
}

QString StorageHelper::nextPhotoPath(const QString &customDir) {
    const QString dir = resolvePhotosDir(customDir);
    return QDir(dir).filePath(QStringLiteral("NopteCam_%1.jpg").arg(makeTimestamp()));
}

QUrl StorageHelper::nextVideoUrl(const QString &customDir) {
    const QString dir = resolveVideosDir(customDir);
    return QUrl::fromLocalFile(QDir(dir).filePath(QStringLiteral("NopteCam_%1.mp4").arg(makeTimestamp())));
}

QString StorageHelper::displayPath(const QString &customDir, const QString &fallbackDir) const {
    const QString trimmed = customDir.trimmed();
    const QString path = trimmed.isEmpty() ? QDir::cleanPath(fallbackDir) : QDir::cleanPath(trimmed);
    const QString home = QDir::cleanPath(QDir::homePath());
    if (path == home) {
        return QStringLiteral("~");
    }
    if (path.startsWith(home + QLatin1Char('/'))) {
        return QStringLiteral("~") + path.mid(home.size());
    }
    return path;
}
