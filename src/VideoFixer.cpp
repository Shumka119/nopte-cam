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

    QString ffprobePath = QStandardPaths::findExecutable("ffprobe");

    setBusy(true);

    QString tempPath = localPath + ".fixed.mp4";

    if (QFile::exists(tempPath)) {
        QFile::remove(tempPath);
    }

    auto runFfmpeg = [this, ffmpegPath, localPath, tempPath](bool copyVideo) {
        QProcess *process = new QProcess(this);

        QStringList args;
        args << "-y" << "-i" << localPath;
        if (copyVideo) {
            args << "-c:v" << "copy";
        } else {
            args << "-c:v" << "libx264" << "-pix_fmt" << "yuv420p"
                 << "-crf" << "20" << "-preset" << "veryfast";
        }
        args << "-c:a" << "aac" << tempPath;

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
    };

    if (ffprobePath.isEmpty()) {
        qWarning() << "ffprobe not found, copying video track";
        runFfmpeg(true);
        return;
    }

    QProcess *probe = new QProcess(this);

    QStringList probeArgs;
    probeArgs << "-v" << "error" << "-select_streams" << "v:0"
              << "-show_entries" << "stream=codec_name,pix_fmt"
              << "-of" << "default=nw=1" << localPath;

    connect(probe, &QProcess::finished, this, [probe, runFfmpeg](int exitCode, QProcess::ExitStatus exitStatus) {
        probe->deleteLater();

        bool copyVideo = true;

        if (exitStatus == QProcess::NormalExit && exitCode == 0) {
            const QString output = QString::fromUtf8(probe->readAllStandardOutput());
            QString codecName;
            QString pixFmt;
            const QStringList lines = output.split('\n', Qt::SkipEmptyParts);
            for (const QString &line : lines) {
                const QString trimmed = line.trimmed();
                if (trimmed.startsWith("codec_name=")) {
                    codecName = trimmed.mid(QStringLiteral("codec_name=").size());
                } else if (trimmed.startsWith("pix_fmt=")) {
                    pixFmt = trimmed.mid(QStringLiteral("pix_fmt=").size());
                }
            }

            if (codecName.isEmpty() || pixFmt.isEmpty()) {
                qWarning() << "could not parse ffprobe output, copying video track";
            } else if (codecName == "h264" && pixFmt == "yuv420p") {
                copyVideo = true;
            } else {
                copyVideo = false;
                qWarning() << "video track is" << codecName << pixFmt
                           << "- re-encoding to yuv420p";
            }
        } else {
            qWarning() << "ffprobe failed with code" << exitCode
                       << ", copying video track:" << probe->readAllStandardError();
        }

        runFfmpeg(copyVideo);
    });

    connect(probe, &QProcess::errorOccurred, this, [probe, runFfmpeg](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            probe->deleteLater();
            qWarning() << "ffprobe failed to start, copying video track";
            runFfmpeg(true);
        }
    });

    probe->start(ffprobePath, probeArgs);
}
