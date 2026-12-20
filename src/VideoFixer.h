#pragma once

#include <QObject>
#include <QPointer>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class QProcess;

class VideoFixer : public QObject {
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool busy READ isBusy NOTIFY busyChanged)

public:
    explicit VideoFixer(QObject *parent = nullptr);
    ~VideoFixer() override;

    bool isBusy() const;

    Q_INVOKABLE void fix(const QUrl &fileUrl);
    Q_INVOKABLE void cancel();

signals:
    void busyChanged();
    void finished(const QString &path);
    void failed(const QString &message);

private:
    bool m_busy = false;
    QPointer<QProcess> m_activeProcess;
    QString m_tempPath;

    void setBusy(bool busy);
    void stopActiveProcess();
};
