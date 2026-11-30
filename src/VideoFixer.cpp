#include "VideoFixer.h"
#include <QStandardPaths>
#include <QFileInfo>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QDebug>

VideoFixer::VideoFixer(QObject *parent) : QObject(parent) {}

bool VideoFixer::isBusy() const {
    return m_busy;
}

void VideoFixer::setBusy(bool busy) {
    if (m_busy != busy) {
        m_busy = busy;
        emit busyChanged();
    }
}

void VideoFixer::fix(const QUrl &fileUrl) {
    if (m_busy) {
        return;
    }

    QString localPath = fileUrl.toLocalFile();
    if (localPath.isEmpty()) {
        emit failed("Invalid local file path");
        return;
    }

    QString ffmpegPath = QStandardPaths::findExecutable("ffmpeg");
    if (ffmpegPath.isEmpty()) {
        emit failed("ffmpeg not found, original file kept");
        return;
    }

    setBusy(true);

    QProcess *process = new QProcess(this);
    QString tempPath = localPath + ".fixed.mp4";

    if (QFile::exists(tempPath)) {
        QFile::remove(tempPath);
    }

    QStringList args;
    args << "-y" << "-i" << localPath << "-c:v" << "copy" << "-c:a" << "aac" << tempPath;

    connect(process, &QProcess::finished, this, [this, process, localPath, tempPath](int exitCode, QProcess::ExitStatus exitStatus) {
        process->deleteLater();
        setBusy(false);

        if (exitStatus == QProcess::NormalExit && exitCode == 0) {
            if (QFile::exists(localPath)) {
                QFile::remove(localPath);
            }
            if (QFile::rename(tempPath, localPath)) {
                emit finished(localPath);
            } else {
                emit failed("Failed to rename fixed temporary file");
            }
        } else {
            QString errorOutput = process->readAllStandardError();
            if (errorOutput.isEmpty()) {
                errorOutput = QString("ffmpeg exited with code %1").arg(exitCode);
            }
            if (QFile::exists(tempPath)) {
                QFile::remove(tempPath);
            }
            emit failed(errorOutput);
        }
    });

    process->start(ffmpegPath, args);
}
