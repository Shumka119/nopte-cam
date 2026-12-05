# NopteCam

A simple cross-platform camera app built with Qt 6 and QML. Take photos, record video with audio, and pick your camera, all from a clean interface.

![NopteCam screenshot](docs/img.png)

## Features

- Live camera preview
- Camera selection
- Photo capture, saved to the system Pictures folder
- Video recording with audio (H.264 + AAC, MP4), saved to the system Videos folder
- Automatic choice of the highest-resolution camera mode with at least 29 fps
- Automatic audio fix after recording (see Requirements)

Files are named `NopteCam_YYYYMMDD_HHMMSS.jpg` / `.mp4`.

## Requirements

- Qt 6 with Qt Quick and Qt Multimedia
- CMake and a C++17 compiler
- `ffmpeg` available in `PATH` (used after recording to re-encode the audio track; the video track is copied without re-encoding). If `ffmpeg` is missing, the original recording is kept as is, and in some players or messengers it may play without sound.
- `ffprobe` available in `PATH` (usually installed together with `ffmpeg`; used to detect the recorded video pixel format so the video track is re-encoded only when needed).

## Build

```bash
git clone <repository-url>
cd nopte-cam
cmake -S . -B build
cmake --build build
./build/NopteCamApp
```

Developed and tested on Linux. Windows support is planned but has not been tested yet.

## Roadmap

- [x] Camera preview and camera selection
- [x] Photo capture
- [x] Video recording with audio
- [x] Recording indicator with timer
- [x] Microphone selection
- [ ] Custom save folders
- [ ] Resolution and FPS selection
- [ ] Camera settings (focus, exposure, white balance, zoom)
- [ ] Polished UI: icons, themes, animations
- [ ] Windows testing and release builds

## Known issues

- Recorded video is encoded as H.264 4:4:4 10-bit and may have a low frame rate (around 10 fps) in weak lighting. This comes from the Qt Multimedia FFmpeg backend and has not been fixed yet.
- Without `ffmpeg` installed, recorded audio may not play in some players.

## License

See the [LICENSE](LICENSE) file.
