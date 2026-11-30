#pragma once

#include <QObject>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class VideoFixer : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool busy READ isBusy NOTIFY busyChanged)

public:
    explicit VideoFixer(QObject *parent = nullptr);

    bool isBusy() const;

    Q_INVOKABLE void fix(const QUrl &fileUrl);

signals:
    void busyChanged();
    void finished(const QString &path);
    void failed(const QString &message);

private:
    bool m_busy = false;
    void setBusy(bool busy);
};
