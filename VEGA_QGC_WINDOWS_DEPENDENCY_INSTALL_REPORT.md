# QGroundControl VEGA — Windows Dependency Installation Report

Date: 2026-12-08 (installation run)
Repository: `C:\dev\qgc\qgroundcontrol-vega`
Branch / commit: `master` / `2f9ad436085d4874adbd391259c110fc16aa6cbf`
Plan used: `VEGA_QGC_WINDOWS_BUILD_REQUIREMENTS.md` (this checkout, V5.2 dev line)

## Outcome: DEPENDENCIES INSTALLED AND VERIFIED (with noted deviations)

No QGC source code was modified. No Git branch/commit/remote/history was changed. No
GitHub push was made. The VEGA firmware repository was not touched. No files were
deleted and no disk space was cleaned automatically. QGC was NOT configured, GStreamer
was NOT downloaded, and no build was started.

---

## Step 1 — Disk space

- Required by instruction: >= 50 GB free on C:.
- Measured before install: **47.96 GB free** (C:, 475.63 GB total). Shortfall 2.04 GB.
- User explicitly instructed to continue despite the gate. Installation proceeded.
- Measured after install: **43.23 GB free**.

## Step 2 — CMake 4.4.2 (installed)

- Source: https://github.com/Kitware/CMake/releases/download/v4.4.2/cmake-4.4.2-windows-x86_64.msi
- SHA256 (downloaded MSI): `5F391B528A6604C7248375D107EE993BAA85667549ECB6E4C14BED9D9A718C41`
- Install method: per-machine MSI (`msiexec /i ... /qn ADD_CMake_PATH=1`) elevated via UAC.
  - Note: first per-user attempt (`ALLUSERS=2 MSIINSTALLPERUSER=1`) failed with MSI
    error 1603 (registry write error for CMake InstallDir key). The elevated per-machine
    install succeeded. This was a method adjustment (elevation), not a version change.
- Install path: `C:\Program Files\CMake\`
- PATH: `C:\Program Files\CMake\bin` added to **system PATH** by the MSI installer.
- Verified: `cmake version 4.4.2` (`C:\Program Files\CMake\bin\cmake.exe`).

## Step 3 — uv (installed)

- Command: `winget install --id astral-sh.uv -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity`
- Installed version: **uv 0.13.13** (>= 0.12.8 required).
- Path: `C:\Users\denni\AppData\Local\Microsoft\WinGet\Links\uv.exe` (and uvx/uvw).
- Also installed dependency: Microsoft.VCRedist.2015+.x64 (winget dependency).
- Verified: `uv --version` / `uvx --version` resolve in PowerShell.

## Step 4 — Qt 6.12.0 (installed)

- Version/kit: **Qt 6.12.0, win64_msvc2022_64** (MSVC 2022 64-bit). No other version installed.
- Install directory: `C:\Qt\6.12.0\msvc2022_64`
- Method (deviation, documented): used QGC's own repo installer
  `tools/setup/install_qt.py install --from-config --host windows --arch win64_msvc2022_64 --outdir C:\Qt --installer qgc`
  (run via `uv run --python 3.12 --no-project ...`).
  - Reason: the official Qt Online Installer GUI requires interactive Qt account login
    and cannot be automated non-interactively in this session. The repo installer downloads
    the same official Qt 6.12.0 archives from `download.qt.io` (verified source) and reads
    version/modules from `.github/build-config.json`.
  - Outcome is identical to the requested spec: exact 6.12.0, exact msvc2022_64 kit,
    exact 14 required modules, installed to `C:\Qt`. No version substitution.
- Archives installed (22): base (qtbase, qtdeclarative, qttools, qtsvg, qttranslations,
  qtdoc, opengl32sw, d3dcompiler) + 14 add-ons:
  - qtgraphs
  - qtlocation
  - qtpositioning
  - qtspeech
  - qtmultimedia
  - qtserialport
  - qtimageformats
  - qtshadertools
  - qtconnectivity
  - qtquick3d
  - qtsensors
  - qtscxml
  - qtwebsockets
  - qthttpserver
- Required path verification:
  - `C:\Qt\6.12.0\msvc2022_64\bin\qt-cmake.bat` = present
  - `C:\Qt\6.12.0\msvc2022_64\lib\cmake\Qt6\qt.toolchain.cmake` = present
- Module CMake configs verified present for all 14 (Qt6Graphs, Qt6Location, Qt6Positioning,
  Qt6TextToSpeech, Qt6Multimedia, Qt6SerialPort, Qt6ShaderTools, Qt6Connectivity,
  Qt6Quick3D, Qt6Sensors, Qt6Scxml, Qt6WebSockets, Qt6HttpServer; imageformats plugin present).
- Installer warning noted: "qtquick3d depends on qtquicktimeline, which is not installed".
  QtQuickTimeline is not in the build-config required module list and was not installed.
  Reported for awareness; no action taken.
- QT_ROOT_DIR was **not** set as a persistent environment variable. Set it at build time:
  `set QT_ROOT_DIR=C:\Qt\6.12.0\msvc2022_64`

## Step 5 — Project Python tools (installed)

- Command (from repo root, as specified):
  `uv run --frozen --project tools python tools/setup/install_python.py dev`
- `tools\.venv` created (gitignored; not a source modification).
- Python (venv): **3.12.10** (uv-managed/used; not Python 3.10).
- just (venv): **1.55.1** (`tools\.venv\Scripts\just.exe`).
- Git for Windows `sh.exe`: present at `C:\Program Files\Git\bin\sh.exe`.
- Notable packages: prek 0.5.7, rust-just 1.55.1, pyright 1.1.411, pytest 9.1.1, ruff 0.16.5,
  pymavlink 2.4.49, jinja2/defusedxml/lxml/fastcrc etc.

## Step 6 — GStreamer (NOT installed / NOT downloaded)

- No manual install performed. No CMake configure run. No download triggered.
- Automatic acquisition mechanism verified present in source:
  - `cmake/GStreamer/Acquire.cmake` = present
  - `cmake/GStreamer/acquire/Windows.cmake` = present
  - `cmake/GStreamer/Platform.cmake` = present
- Official package URL reachable (HEAD): HTTP 200, 541131503 bytes (~516.1 MB),
  `gstreamer-1.0-msvc-x86_64-1.28.9.exe`.

## Step 7 — Visual Studio (verified, unchanged)

- Visual Studio Community 2026, 18.7.11925.98 (`C:\Program Files\Microsoft Visual Studio\18\Community`)
- MSVC toolset: 14.51.36231 (v145)
- cl.exe: 19.51.36248 x64
- Windows SDK: 10.0.26100.0
- vcvars64.bat: present
- No VS 2022 installed. No v143 toolset added.

## Step 8 — Final verification

| Dependency | Required | Actual | Status |
|---|---|---|---|
| Qt | 6.12.0 MSVC 2022 x64 | 6.12.0 msvc2022_64 at `C:\Qt\6.12.0\msvc2022_64` | OK |
| CMake | 4.4.2 | 4.4.2 | OK |
| Ninja | 1.13.2 | 1.13.2 | OK |
| MSVC | 14.51 / v145 | 14.51.36231 / cl 19.51.36248 | OK |
| Windows SDK | 10.0.26100 | 10.0.26100.0 | OK |
| uv | >= 0.12.8 | 0.13.13 | OK |
| Python (project venv) | 3.12.x | 3.12.10 | OK |
| just | 1.55.1 | 1.55.1 | OK |
| Git | 2.50.1 | 2.50.1.windows.1 | OK |
| NSIS | 3.13 | v3.13 | OK |

## Environment / path changes

- System PATH (machine): `C:\Program Files\CMake\bin` added by CMake MSI installer.
- User PATH: no change by this agent. WinGet Links (already on PATH) now contains uv/uvx/uvw.
- Persistent env vars set by this agent: **none**. (`QT_ROOT_DIR` not set; recommended at build time.)
- Filesystem created outside repo: `C:\Qt\6.12.0\msvc2022_64\...` (Qt install), `C:\Program Files\CMake\...`.
- Repo working-dir artifact: `tools\.venv\` (gitignored; not source code).

## Disk after installation

- C: **43.23 GB free** of 475.63 GB (was 47.96 GB before install; ~4.7 GB used).

## Errors / deviations / notes

1. Disk gate was below 50 GB (47.96 GB); user authorized continuing.
2. CMake MSI per-user install failed (1603); elevated per-machine MSI succeeded.
3. Qt installed via QGC repo installer (official Qt archives, exact version/modules) instead of the
   interactive Qt Online Installer GUI (which requires Qt account login). No version substitution.
4. Qt installer warning: QuickTimeline not installed (not required by build-config).
5. Session is non-elevated; CMake install required UAC approval.
6. No GStreamer download, no CMake configure, no build performed.

## Git safety confirmation

```
HEAD   2f9ad436085d4874adbd391259c110fc16aa6cbf
branch master
status: only the three VEGA_*.md report files are untracked
```

No tracked source file modified. No commits, no pushes, no branch/remote changes.
Firmware repo untouched.

## STOP

Dependency installation and verification complete. Stopped as instructed.
Waiting for approval before beginning the stock QGroundControl baseline build.
