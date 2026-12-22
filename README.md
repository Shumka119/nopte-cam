# NopteCam

[![CI](https://github.com/Shumka119/nopte-cam/actions/workflows/ci.yml/badge.svg)](https://github.com/Shumka119/nopte-cam/actions/workflows/ci.yml)

A clean, cross-platform desktop camera application built with Qt 6, QML, and C++17. Capture photos, record video with audio, monitor microphone input levels, and fine-tune camera settings from a responsive dark interface.

![NopteCam screenshot](docs/img.png)

## Features

- **Live camera preview** with mirror mode and 3×3 rule-of-thirds composition grid
- **Camera & microphone selection** with automatic hot-plug detection and a live microphone VU meter
- **Resolution & FPS selector** with automatic deduplication of camera modes and best-mode fallback
- **Photo capture** with shutter animation, toast feedback, circular last-photo thumbnail, and collision-safe naming
- **Video recording** (H.264 + AAC MP4) with pause/resume, recording timer, and photo capture while recording
- **Self-timer** (`3s`, `5s`, `10s`) with fullscreen countdown overlay and instant cancel
- **Screen flash** for photos and edge ring light for low-light video recording
- **Dynamic camera controls** (zoom, exposure compensation, white balance, focus mode) shown automatically when supported by the camera
- **Custom save folders** for photos and videos with one-click reset to system defaults
- **Persistent settings** across launches (window size, devices, format, folders, view toggles, timer, flash, mute state)
- **Automatic post-processing** via `ffmpeg` / `ffprobe` to ensure compatible H.264 `yuv420p` + AAC MP4 files with `+faststart`

Captured files are named `NopteCam_YYYYMMDD_HHMMSS.jpg` / `.mp4` (with an automatic `_1`, `_2` suffix if multiple captures occur within the same second).

## Keyboard shortcuts

| Shortcut | Action |
| --- | --- |
| `Space` / `Enter` | Take photo or start / stop recording |
| `Esc` | Cancel countdown, close settings menu, or exit fullscreen |
| `P` | Pause / resume recording |
| `M` | Mute / unmute microphone |
| `F` | Toggle screen flash |
| `V` | Switch between photo and video mode |
| `G` | Toggle 3×3 composition grid |
| `H` | Toggle mirror preview |
| `F11` | Toggle fullscreen |

## Architecture

- **C++ (`src/`, registered as `QML_ELEMENT`)**:
  - `VideoFixer` — inspects recorded MP4 streams with `ffprobe` and runs `ffmpeg` asynchronously to fix audio compatibility, re-encode non-`yuv420p` video tracks, apply `-movflags +faststart`, and safely replace the file via backup/rollback.
  - `AudioLevelMonitor` — reads live audio input through `QAudioSource`, calculates dB-scaled RMS levels across PCM formats, and stays inactive while muted, recording, or with settings closed.
  - `StorageHelper` — handles cross-platform `QUrl`/path conversion, directory creation with fallback, collision-safe filenames, and display path formatting.
- **QML UI**:
  - `Main.qml` — capture session orchestration, shortcuts, dialogs, persistent `Settings`, and graceful shutdown guards.
  - `Theme.qml` — centralized singleton for colors, typography, animation timings, and window-adaptive `dp()` scaling.
  - Reusable components: `SideMenu`, `RecordingControls`, `TimerButton`, `CountdownOverlay`, `FlashOverlay`, `GridOverlay`, `ToastBanner`, `AudioMeterBar`, `FolderRow`, `SliderRow`, `ToggleRow`, `SelectorBox`, `AppButton`, `AppToolTip`.

## Requirements

- Qt 6 (`Core`, `Gui`, `Quick`, `QuickControls2`, `QuickDialogs2`, `QuickEffects`, `Multimedia`)
- CMake 3.16+ and a C++17 compiler
- `ffmpeg` and `ffprobe` in `PATH` (optional, recommended). Used after video recording to ensure broadly compatible AAC audio, H.264 `yuv420p` pixel format, and MP4 `faststart`. Without `ffmpeg`, the raw recording is kept as-is.

## Build & Install

```bash
git clone https://github.com/Shumka119/nopte-cam.git
cd nopte-cam
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
./build/NopteCamApp
```

Run QML static analysis:

```bash
cmake --build build --target NopteCamApp_qmllint
```

Install system-wide on Linux (binary, `.desktop` launcher, and SVG icon):

```bash
cmake --install build --prefix ~/.local
```

## Roadmap

- [x] Camera preview, mirror mode, and composition grid
- [x] Camera and microphone selection with hot-plug support
- [x] Photo capture with shutter feedback and thumbnail preview
- [x] Video recording with audio, pause/resume, and recording timer
- [x] Self-timer and screen flash / video ring light
- [x] Live microphone input level meter
- [x] Resolution and FPS selection
- [x] Custom save folders and persistent settings
- [x] Dynamic camera controls (zoom, exposure, white balance, focus)
- [x] Keyboard shortcuts, tooltips, and toast notifications
- [x] Linux install rules and GitHub Actions CI (Linux & Windows)
- [ ] Windows runtime testing and packaged releases

## Known issues

- In low light, some webcams drop frame rate automatically depending on the camera firmware and Qt Multimedia FFmpeg backend.
- Without `ffmpeg` installed, raw recordings from the Qt Multimedia FFmpeg backend may use non-standard pixel formats or audio tracks that some players and messengers do not play properly.

## License

See the [LICENSE](LICENSE) file.
