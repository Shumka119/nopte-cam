#pragma once

#include <QObject>
#include <QString>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class StorageHelper : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QString defaultPhotosDir READ defaultPhotosDir CONSTANT)
    Q_PROPERTY(QString defaultVideosDir READ defaultVideosDir CONSTANT)

public:
    explicit StorageHelper(QObject *parent = nullptr);

    QString defaultPhotosDir() const;
    QString defaultVideosDir() const;

    Q_INVOKABLE QString toLocalPath(const QUrl &url) const;
    Q_INVOKABLE QUrl toFileUrl(const QString &path) const;
    Q_INVOKABLE QString resolvePhotosDir(const QString &customDir) const;
    Q_INVOKABLE QString resolveVideosDir(const QString &customDir) const;
    Q_INVOKABLE QString nextPhotoPath(const QString &customDir);
    Q_INVOKABLE QUrl nextVideoUrl(const QString &customDir);
    Q_INVOKABLE QString displayPath(const QString &customDir, const QString &fallbackDir) const;

private:
    QString m_lastSecond;
    int m_sequence = 0;

    QString resolveDir(const QString &customDir, const QString &fallbackDir) const;
    QString makeTimestamp();
};
