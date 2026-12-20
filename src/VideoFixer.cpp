#include "VideoFixer.h"
#include <QStandardPaths>
#include <QFileInfo>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QDebug>

VideoFixer::VideoFixer(QObject *parent) : QObject(parent) {}

VideoFixer::~VideoFixer() {
    stopActiveProcess();
}

bool VideoFixer::isBusy() const {
    return m_busy;
}

void VideoFixer::setBusy(bool busy) {
    if (m_busy != busy) {
        m_busy = busy;
        emit busyChanged();
    }
}

void VideoFixer::stopActiveProcess() {
    if (m_activeProcess) {
        QProcess *proc = m_activeProcess;
        m_activeProcess = nullptr;
        proc->disconnect(this);
        if (proc->state() != QProcess::NotRunning) {
            proc->terminate();
            if (!proc->waitForFinished(1500)) {
                proc->kill();
                proc->waitForFinished(1000);
            }
        }
        proc->deleteLater();
    }

    if (!m_tempPath.isEmpty()) {
        if (QFile::exists(m_tempPath)) {
            QFile::remove(m_tempPath);
        }
        m_tempPath.clear();
    }
}

void VideoFixer::cancel() {
    if (!m_busy) {
        return;
    }
    stopActiveProcess();
    setBusy(false);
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
    m_tempPath = tempPath;

    if (QFile::exists(tempPath)) {
        QFile::remove(tempPath);
    }

    auto runFfmpeg = [this, ffmpegPath, localPath, tempPath](bool copyVideo) {
        QProcess *process = new QProcess(this);
        m_activeProcess = process;

        QStringList args;
        args << "-y" << "-i" << localPath;
        if (copyVideo) {
            args << "-c:v" << "copy";
        } else {
            args << "-c:v" << "libx264" << "-pix_fmt" << "yuv420p"
                 << "-crf" << "20" << "-preset" << "veryfast";
        }
        args << "-c:a" << "aac" << "-movflags" << "+faststart" << tempPath;

        connect(process, &QProcess::finished, this, [this, process, localPath, tempPath](int exitCode, QProcess::ExitStatus exitStatus) {
            if (m_activeProcess == process) {
                m_activeProcess = nullptr;
            }
            m_tempPath.clear();
            process->deleteLater();
            setBusy(false);

            if (exitStatus == QProcess::NormalExit && exitCode == 0) {
                const QString backupPath = localPath + ".bak";
                if (QFile::exists(backupPath)) {
                    QFile::remove(backupPath);
                }

                bool backedUp = false;
                if (QFile::exists(localPath)) {
                    if (!QFile::rename(localPath, backupPath)) {
                        QFile::remove(tempPath);
                        emit failed("Failed to replace original video file");
                        return;
                    }
                    backedUp = true;
                }

                if (QFile::rename(tempPath, localPath)) {
                    if (backedUp) {
                        QFile::remove(backupPath);
                    }
                    emit finished(localPath);
                } else {
                    if (backedUp) {
                        QFile::rename(backupPath, localPath);
                    }
                    QFile::remove(tempPath);
                    emit failed("Failed to rename fixed temporary file");
                }
            } else {
                QString errorOutput = QString::fromUtf8(process->readAllStandardError());
                if (errorOutput.isEmpty()) {
                    errorOutput = QString("ffmpeg exited with code %1").arg(exitCode);
                }
                if (QFile::exists(tempPath)) {
                    QFile::remove(tempPath);
                }
                emit failed(errorOutput);
            }
        });

        connect(process, &QProcess::errorOccurred, this, [this, process, tempPath](QProcess::ProcessError error) {
            if (error == QProcess::FailedToStart) {
                if (m_activeProcess == process) {
                    m_activeProcess = nullptr;
                }
                m_tempPath.clear();
                process->deleteLater();
                if (QFile::exists(tempPath)) {
                    QFile::remove(tempPath);
                }
                setBusy(false);
                emit failed("Failed to start ffmpeg, original file kept");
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
    m_activeProcess = probe;

    QStringList probeArgs;
    probeArgs << "-v" << "error" << "-select_streams" << "v:0"
              << "-show_entries" << "stream=codec_name,pix_fmt"
              << "-of" << "default=nw=1" << localPath;

    connect(probe, &QProcess::finished, this, [this, probe, runFfmpeg](int exitCode, QProcess::ExitStatus exitStatus) {
        if (m_activeProcess == probe) {
            m_activeProcess = nullptr;
        }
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

    connect(probe, &QProcess::errorOccurred, this, [this, probe, runFfmpeg](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            if (m_activeProcess == probe) {
                m_activeProcess = nullptr;
            }
            probe->deleteLater();
            qWarning() << "ffprobe failed to start, copying video track";
            runFfmpeg(true);
        }
    });

    probe->start(ffprobePath, probeArgs);
}
