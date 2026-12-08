# QGroundControl VEGA — Windows Build Requirements & Environment Audit

Audit date: 2026-12-08
Source: `C:\dev\qgc\qgroundcontrol-vega`
Branch / commit: `master` / `2f9ad436085d4874adbd391259c110fc16aa6cbf`
Source identity: upstream QGroundControl `master`, V5.2 development line (retained deliberately; no downgrade to v5.1.5)
Machine: Ryzen 7 7840HS, 16 GB RAM, Windows 11 Home 64-bit (build 26300)
Audit mode: read-only. Nothing was installed, and no Git state, source file, remote, or firmware repository was changed.

---

## Executive summary

| Item | Required by this source | Present on machine | Status |
|---|---|---|---|
| Qt | **6.12.0 exactly**, kit `win64_msvc2022_64` (x64) | None | **Missing** |
| CMake | **≥ 3.28** (CI pins 4.4.2) | None | **Missing** |
| Ninja | 1.13.2 (CI pin) | 1.13.2 | OK |
| MSVC | 2022 or 2026 (Qt 6.12 supports both); QGC docs/CI use 2022 | VS 2026 18.7.3, MSVC 14.51 (v145) | OK |
| Windows SDK | Not pinned; 10.0.x | 10.0.26100.0 | OK |
| GStreamer | 1.28.9 MSVC x86_64 (auto-downloaded; min 1.20.0) | None | Auto-installed at configure |
| Python | 3.12 (locked via `/uv`); 3.10 is on PATH | 3.12 installed, 3.10 first on PATH | Mostly OK |
| uv | ≥ 0.12.8 | None | **Missing** |
| just | 1.55.1 (via `rust-just` in tools venv) | None | **Missing** |
| NSIS | Any 3.x (installer packaging) | 3.13 | OK |
| Git / `sh` | Git for Windows | 2.50.1; `C:\Program Files\Git\bin\sh.exe` | OK |
| Free disk | ~25–30 GB for deps + one Debug build | **34.87 GB** (C: only) | Tight |

**Short answer: yes, this exact source can be built on this machine — but only after installing Qt 6.12.0, CMake, uv and just (GStreamer arrives automatically).** The blocker is disk headroom, not hardware. VS 2026/MSVC v145 is officially supported by Qt 6.12, so a separate VS 2022 install is **not** required.

---

# PHASE 1 — Build requirements read from this checkout

All values below come from the checked-out source at `2f9ad436…`, not from v5.1.5 knowledge.

## 1.1 Single source of truth: `.github/build-config.json`

```json
"qt": {
  "version": "6.12.0",
  "minimum_version": "6.12.0",
  "modules": "qtgraphs qtlocation qtpositioning qtspeech qtmultimedia qtserialport
              qtimageformats qtshadertools qtconnectivity qtquick3d qtsensors
              qtscxml qtwebsockets qthttpserver"
},
"build": {
  "cmake_minimum_version": "3.28",
  "cmake_version": "4.4.2",
  "ninja_version": "1.13.2",
  "platform_workflows": "Linux,Windows,MacOS,Android,iOS"
},
"gstreamer": {
  "version": { "minimum": "1.20.0", "sdk": "1.28.9" }
}
```

The docs state Qt is version-pinned "**(only)**" and that the pinned versions are defined in this file.

### Qt version window is exact

`cmake/CustomOptions.cmake` maps the config into both bounds:

```cmake
set(QGC_QT_MINIMUM_VERSION "${QGC_CONFIG_QT_MINIMUM_VERSION}" ...)  # 6.12.0
set(QGC_QT_MAXIMUM_VERSION   "${QGC_CONFIG_QT_VERSION}"         ...)  # 6.12.0
```

`CMakeLists.txt` then calls `find_package(Qt6 6.12.0...6.12.0 ...)`.
**Consequence: install exactly 6.12.0.** A 6.12.1+ kit falls outside the accepted range and configure fails; a 6.11.x kit is below the minimum.

### Required Qt modules (14)

`qtgraphs`, `qtlocation`, `qtpositioning`, `qtspeech`, `qtmultimedia`, `qtserialport`, `qtimageformats`, `qtshadertools`, `qtconnectivity`, `qtquick3d`, `qtsensors`, `qtscxml`, `qtwebsockets`, `qthttpserver`.

Base requirements from `find_package`: `Core`, `Gui`, `Concurrent`, `Graphs`, `HttpServer`, `LinguistTools`; optional `Bluetooth`, `OpenGL`, `QuickTest`, `SerialPort`, `Test`. The "Additional Libraries" set in the Qt installer covers the 14 listed modules.

Verified in the Qt online repository that **every one of these packages exists for `win64_msvc2022_64` in 6.12.0** (`qt.qt6.6120.addons.qtgraphs.win64_msvc2022_64`, `…qtlocation…`, `…qtpositioning…`, `…qtspeech…`, `…qtmultimedia…`, `…qtserialport…`, `…qtimageformats…`, `…qtshadertools…`, `…qtconnectivity…`, `…qtquick3d…`, `…qtsensors…`, `…qtscxml…`, `…qtwebsockets…`, `…qthttpserver…`).

## 1.2 Qt MSVC kit and architecture

`cmake/presets/Windows.json`:

- Generator: **Ninja**
- Toolchain: `$penv{QT_ROOT_DIR}/lib/cmake/Qt6/qt.toolchain.cmake`
- x64 presets: `Windows` (Release) and `Windows-debug`, binary dirs `build/Windows` and `build/Windows-debug`
- ARM64 presets exist but are irrelevant here.

`.github/workflows/windows.yml` (x64 leg):

```yaml
arch: win64_msvc2022_64
preset: Windows
package: QGroundControl-installer-AMD64
```

`tools/setup/qt_installer/repo.py` maps `windows → win64_msvc2022_64` and the install directory resolves to:

```
<Qt root>\6.12.0\msvc2022_64
```

So the kit is **Qt 6.12.0 → MSVC 2022 64-bit**, architecture **x86_64**, installed directory name **`msvc2022_64`**. The "2022" in the name is Qt's ABI package name; it does not force you to use a 2022 compiler (see Phase 3).

## 1.3 Compiler / toolchain requirements

- Docs (`docs/en/qgc-dev-guide/getting_started/index.md`): "An **MSVC 2022** C++ toolchain is required", VS 2022 Build Tools with _C++ build tools_ or VS 2022 Community with _Desktop development with C++_. This is the CI-tested toolchain (GitHub `windows-2022`).
- C++ standard: **C++20**, required — `cmake/Toolchain.cmake`:
  ```cmake
  set(CMAKE_CXX_STANDARD 20)
  set(CMAKE_CXX_STANDARD_REQUIRED ON)
  ```
- Warnings: **warnings-as-errors is ON by default** — `cmake/CustomOptions.cmake`:
  ```cmake
  option(QGC_ENABLE_WERROR "Treat compiler warnings as errors for QGC source code" ON)
  ```
  This matters for a newer compiler (see Phase 3 risk R1).
- No explicit `MSVC_VERSION` minimum or maximum gate was found in the build files.

## 1.4 CMake and Ninja

- Minimum: **3.28** (`cmake_minimum_required(VERSION 3.28)` and an explicit fatal error if lower).
- CI installs exactly **CMake 4.4.2** and **Ninja 1.13.2** (`.github/actions/build-setup/action.yml` → `lukka/get-cmake@v4.4.2`).
- Local `just` recipes run CMake from the locked tool environment; command-line use requires a new-enough `cmake` on PATH.

## 1.5 GStreamer

- Version: SDK **1.28.9**, minimum 1.20.0 (`.github/build-config.json`).
- Platform: **Windows MSVC x86_64** (`windows_msvc_x64`), package `gstreamer-1.0-msvc-x86_64-1.28.9.exe`.
- Acquisition: **automatic at CMake configure time** — `cmake/GStreamer/acquire/Windows.cmake` downloads it into `CPM_SOURCE_CACHE` (`<repo>/.cache/CPM`), runs the official installer silently with `/VERYSILENT /CURRENTUSER /portable=1`, and validates `bin/pkg-config.exe`, headers, plugins, and `gstreamer-1.0.pc`.
- Video is **ON by default**: `option(QGC_ENABLE_GST_VIDEOSTREAMING "Enable GStreamer video backend" ON)`.
- Download size (verified via HTTP HEAD): **516.1 MB**. Installed ≈ 1.5–2.5 GB in `.cache/CPM` plus the cached installer.
- Can be disabled with `-DQGC_ENABLE_GST_VIDEOSTREAMING=OFF` to save ~2.5 GB and time, at the cost of the GStreamer video backend (Qt Multimedia fallback remains).

## 1.6 Python and tooling

- `tools/.python-version` → **3.12**.
- `tools/pyproject.toml` → `requires-python = ">=3.12"`; **uv required-version `>=0.12.8`**.
- CMake creates `tools/.venv` with uv on first configure; the host Python is not used for generators.
- Build-time Python packages (locked, `scripts` group): `packaging`, `defusedxml`, `lxml`, `fastcrc`, `jinja2` (plus `pymavlink` generators at build time). Dev group adds `just` (`rust-just 1.55.1`), `prek`, test tools.
- `just` is a Rust binary shipped as the `rust-just` Python package into `tools/.venv`; it is not a system package.
- On Windows, `just` runs recipes with `sh` — Git for Windows `bin` must be on PATH (present: `C:\Program Files\Git\bin\sh.exe`).

## 1.7 Other external dependencies

| Dependency | Need | Notes |
|---|---|---|
| Git for Windows | Required at configure (version string) and for `just`'s `sh` | 2.50.1 present |
| NSIS | Required only for `qgc-package` (installer) | 3.13 present at `C:\Program Files (x86)\NSIS` |
| ccache | **Optional** compiler cache; used if on PATH | Not installed; build works without it |
| Vulkan SDK | **Optional**; `find_package(Vulkan QUIET)` then CPM downloads `Vulkan-Headers` | Not needed |
| OpenSSL | Not required for Windows desktop (Qt uses Schannel) | — |
| MSVC redistributable | Bundled/handled by packaging | — |

Note: this clone has **no tags**, so `cmake/modules/Git.cmake` stamps the version from the commit hash (`2f9ad4360`) rather than `v5.2.0-dev`. Builds still work; packaging/version strings will show the hash.

---

# PHASE 2 — Windows environment audit (current values)

## 2.1 Hardware / OS

| Item | Value |
|---|---|
| OS | Windows 11 Home Single Language, 64-bit, build **26300** |
| CPU | AMD Ryzen 7 7840HS — 8 cores / 16 threads, 3.8 GHz |
| RAM | 15.29 GB usable; **4.21 GB free** at audit time |
| Page file | 12.8 GB allocated, 0.9 GB in use |
| GPU | Radeon 780M (integrated) |

## 2.2 Disk (rechecked)

| Volume | Size | Free |
|---|---|---|
| **C:** (only fixed volume) | 475.63 GB | **34.87 GB** |
| Unlettered fixed volume | 1.03 GB | 0.12 GB |

Previous audit reported ~35.7 GB on C: and 7.23 GB on D:. **There is no D: volume now**; only C: is usable. Free space has decreased slightly to **34.87 GB**.

## 2.3 Toolchain inventory

| Tool | Found | Version | Assessment |
|---|---|---|---|
| Git | `C:\Program Files\Git\cmd\git.exe` | 2.50.1.windows.1 | OK |
| Git `sh` | `C:\Program Files\Git\bin\sh.exe` | — | OK (needed by `just`) |
| CMake | **not found** | — | **Missing** |
| Ninja | `…\WinGet\Links\ninja.exe` | 1.13.2 | OK (matches CI pin) |
| uv | **not found** | — | **Missing** |
| just | **not found** | — | **Missing** (install via uv) |
| ccache | **not found** | — | Optional; absent |
| Python (PATH) | `…\Python310\python.exe` | 3.10.6 | Too old, but not used when uv is present |
| Python 3.12 | `…\Python312\python.exe` (via `py -3.12`) | 3.12 | OK |
| winget | `…\WindowsApps\winget.exe` | 1.29.380 | Available |

## 2.4 Visual Studio / MSVC / SDK

`vswhere`:

```
Visual Studio Community 2026 — 18.7.3 (installationVersion 18.7.11925.98)
Path: C:\Program Files\Microsoft Visual Studio\18\Community
```

| Component | Detail |
|---|---|
| MSVC toolset installed | **14.51.36231 → v145** only |
| `cl.exe` | `…\18\Community\VC\Tools\MSVC\14.51.36231\bin\Hostx64\x64\cl.exe`, version 14.51.36248.0 |
| v143 (VS 2022) toolset | **Not installed** (no 14.4x toolset directory) |
| Windows SDK | **10.0.26100.0** (Include + Lib present) |
| `vcvars64.bat` | Present at `…\18\Community\VC\Auxiliary\Build\vcvars64.bat` |
| VS Installer | Present at `C:\Program Files (x86)\Microsoft Visual Studio\Installer\setup.exe` |
| `C:\Program Files\Microsoft Visual Studio\2022` | Exists but is **empty** — leftover folder, not an installation |
| `C:\Program Files\Microsoft Visual Studio\18` size | 4.25 GB |
| Windows Kits size | 1.65 GB |

Caution: `vswhere` reports an `expirationDate` of 2026-09-23 for this Community instance. The install is marked complete and launchable; if VS prompts for sign-in/licensing, sign in once before building. This does not affect the compiler.

## 2.5 Qt, GStreamer, NSIS, extras

| Item | Result |
|---|---|
| `C:\Qt` | Does not exist |
| `C:\Users\denni\Qt` | Does not exist |
| Qt anywhere on PATH | None; no `QT_ROOT_DIR`/`QTDIR` env vars |
| GStreamer | No `C:\gstreamer`, no `GSTREAMER_1_0_ROOT_*` env var |
| NSIS | `C:\Program Files (x86)\NSIS`, `makensis` **v3.13** |
| Vulkan SDK | Not installed |
| WSL / Android SDK / Maven | Present but irrelevant for this Windows desktop build |

## 2.6 Source checkout state (unchanged)

- `C:\dev\qgc\qgroundcontrol-vega`, `master`, HEAD `2f9ad436…`
- Working tree clean before this audit; source tree ≈ 0.60 GB including `.git`
- No `build/` or `.cache/` directory yet (fresh clone)
- The only added file is this report

---

# PHASE 3 — Compatibility: VS 2026 / MSVC v145 with Qt 6.12

## 3.1 Official statements

- **Qt 6.12 supported platforms** (Windows table) lists, for Windows 11 x86_64:
  `Compiler: MSVC 2026, MSVC 2022, Mingw-w64 15.1`.
  → MSVC 2026 / v145 is an officially supported compiler for Qt 6.12.
- **Qt online repository for 6.12.0** contains only `qt6_6120_msvc2022_64` (plus ARM64 and MinGW). There is **no `msvc2026` kit**. The binary Qt libraries are therefore built with the MSVC 2022 toolset (v143).
- **Microsoft** states MSVC 14.50+ (v145, VS 2026) preserves binary compatibility with code built by VS 2015 and later, and VS 2026 can additionally install the **v143** toolset side-by-side.
- Consequently: compiling QGC 6.12 with **MSVC 14.51 (v145)** and linking the **msvc2022-built Qt 6.12.0** libraries is the supported combination — not a guess.

## 3.2 Is VS 2022 / v143 required?

**No.** Two supported paths:

1. **Recommended: use the installed VS 2026 / v145** with the `win64_msvc2022_64` Qt kit.
   - No extra Visual Studio installation; Windows SDK 10.0.26100 and `vcvars64.bat` are already present.
   - Matches Qt's supported-platform statement and Microsoft's binary-compatibility guarantee.
2. **Conservative fallback: add the v143 toolset to VS 2026** only if needed.
   - Why you might: QGC enables `-Werror` by default and CI is validated with v143 on `windows-2022`. A newer compiler can introduce new warnings, which would then be errors.
   - Minimum installation: VS Installer → **Modify** the existing VS 2026 Community → **Individual components** → **"MSVC v143 - VS 2022 C++ x64/x86 build tools (Latest)"** (optionally with the matching Spectre-mitigated libs, not needed here). Keep the already-installed Windows 11 SDK 10.0.26100.
   - Adds roughly **2.5–3.5 GB**. Then select v143 via the developer prompt (`vcvars64.bat -vcvars_ver=14.4x`) or CMake `-T` is not applicable with Ninja; set the environment instead.

Because Qt 6.12 explicitly supports MSVC 2026, path 1 is the primary plan; v143 is a contingency, not a prerequisite.

## 3.3 Residual compatibility risks

| ID | Risk | Likelihood | Mitigation |
|---|---|---|---|
| R1 | New MSVC 14.51 warnings fail the build because `QGC_ENABLE_WERROR=ON` | Medium | Configure with `-DQGC_ENABLE_WERROR=OFF`; or install v143 toolset; or fix/suppress warnings (VEGA code) |
| R2 | Building outside a developer prompt → Ninja cannot find `cl.exe` | Certain if skipped | Always run from **x64 Native Tools Command Prompt for VS 2026**, or call `vcvars64.bat` first |
| R3 | Qt 6.12.1 installed by mistake → rejected by the 6.12.0 exact bound | Medium | Pin 6.12.0 in the Qt installer; use the _Archive_ filter if it is not listed |
| R4 | C: has 34.87 GB free; Debug build + GStreamer + Qt can exhaust it | High | Free ≥ 15 GB before starting; see Phase 4 estimates |
| R5 | 16 GB RAM with 16 parallel jobs may thrash (only 4.2 GB free at audit) | Medium | Close applications; build with `--parallel 8` |
| R6 | No tags → version string is the commit hash | Certain | Accept for now; fetching tags later requires an approved write step |

---

# PHASE 4 — Exact installation checklist

Nothing below has been executed. Perform in the order given.

## Step 0 — Free disk space first (do this before installing)

- Target: **≥ 50 GB free on C:** (free at least **15 GB**; 20–25 GB if you want Debug + Release + installer).
- Reasonable candidates: old Visual Studio/Windows SDK leftovers, unused games, `C:\Windows\Temp`, WinSxS cleanup (`Dism /Online /Cleanup-Image /StartComponentCleanup`), Docker/WSL images, browser caches, old installers.
- The empty `C:\Program Files\Microsoft Visual Studio\2022` folder can be removed, but it is empty and saves nothing.

## Step 1 — Confirm Visual Studio 2026 C++ toolchain (already satisfied)

1. Open **Visual Studio Installer** (`C:\Program Files (x86)\Microsoft Visual Studio\Installer\setup.exe`).
2. Confirm **Desktop development with C++** is installed with:
   - MSVC v145 x64/x86 build tools (14.51) — present
   - Windows 11 SDK **10.0.26100** — present
3. Launch VS once to confirm licensing/sign-in, as `vswhere` reports a past `expirationDate`.
4. Optional fallback only: add **MSVC v143 – VS 2022 C++ x64/x86 build tools (Latest)** (~2.5–3.5 GB).

Download page: https://visualstudio.microsoft.com/downloads/

## Step 2 — Install CMake 4.4.2 (missing)

- MSI (verified, 37.3 MB): https://github.com/Kitware/CMake/releases/download/v4.4.2/cmake-4.4.2-windows-x86_64.msi
- Or ZIP: https://github.com/Kitware/CMake/releases/download/v4.4.2/cmake-4.4.2-windows-x86_64.zip
- During install choose **Add CMake to the system PATH**.
- Verify: `cmake --version` → `cmake version 4.4.2`.

(Any CMake ≥ 3.28 works, but 4.4.2 matches CI exactly.)

## Step 3 — Install uv (missing)

- Official guide: https://docs.astral.sh/uv/getting-started/installation/
- Windows PowerShell: `winget install --id astral-sh.uv -e` (or the official `irm https://astral.sh/uv/install.ps1 | iex`)
- Requires **≥ 0.12.8** (pinned in `tools/pyproject.toml`).
- Verify: `uv --version`.
- uv will provide **Python 3.12** to the build even though 3.10 is first on PATH.

## Step 4 — Install Qt 6.12.0 (missing; largest download)

Installer (56 MB, verified): https://download.qt.io/official_releases/online_installers/qt-online-installer-windows-x64-online.exe

Installer steps:

1. Run the installer; sign in with a (free) Qt account.
2. Choose **Custom installation**.
3. Installation folder: **`C:\Qt`** (QGC's `tools/configure.py` searches `C:\Qt` before `~/Qt`; `C:\Users\denni\Qt` also works if you prefer `just qt`).
4. Select exactly:
   - **Qt → Qt 6.12.0 → MSVC 2022 64-bit** (`win64_msvc2022_64`)
   - If 6.12.0 is not listed: tick **Archive** and click **Filter**.
5. Under **Additional Libraries**, select **all** listed modules (this supplies the 14 required modules: Graphs, Location, Positioning, Speech, Multimedia, Serial Port, Image Formats, Shader Tools, Connectivity, Quick 3D, Sensors, SCXML, WebSockets, HTTP Server).
6. Deselect **Qt Design Studio**, Qt Creator (optional), Android/iOS kits, Sources (optional), and Debug Information (optional, saves ~GB).
7. Do **not** install any 6.12.1+ kit in addition; the version bound is exact.

Resulting path (used by CMake):

```
C:\Qt\6.12.0\msvc2022_64\bin\qt-cmake.bat
C:\Qt\6.12.0\msvc2022_64\lib\cmake\Qt6\qt.toolchain.cmake
```

Alternative (repo-native, still needs uv + just): `just qt --dry-run`, then `just qt` — installs the same version/modules into `C:\Users\denni\Qt`. Do not do both.

Disk: ~3.5 GB installed (project docs, measured for 6.12.0 in Nov 2026) + ~0.3–0.4 GB installer downloads.

## Step 5 — Create the locked Python tool environment and `just` (missing)

From the repo root, in a normal PowerShell:

```bat
cd C:\dev\qgc\qgroundcontrol-vega
uv run --frozen --project tools python tools/setup/install_python.py dev
tools\.venv\Scripts\activate.bat
```

- This installs `just` (`rust-just 1.55.1`), `prek`, and the build/test tooling into `tools\.venv`.
- Verify: `just --version` → 1.55.1; `python --version` → 3.12.x inside the venv.
- Disk: ~0.3–0.6 GB (venv + managed Python).

## Step 6 — GStreamer 1.28.9 (no manual install normally)

- **Automatic:** the first CMake configure downloads `gstreamer-1.0-msvc-x86_64-1.28.9.exe` (516 MB) into `.cache/CPM`, installs it silently (`/CURRENTUSER /portable=1`), and validates the SDK. No admin rights, no system PATH changes.
- **Manual fallback** (offline/failed download): install the same MSVC x86_64 **1.28.9** package from https://gstreamer.freedesktop.org/download/#windows — direct file:
  https://gstreamer.freedesktop.org/data/pkg/windows/1.28.9/msvc/gstreamer-1.0-msvc-x86_64-1.28.9.exe
  then point CMake at it (`-DGStreamer_ROOT_DIR=…`) or let QGC detect it.
- **Skip entirely** (saves ~2.5 GB and build time, loses the GStreamer backend):
  `-DQGC_ENABLE_GST_VIDEOSTREAMING=OFF`.
- Disk: ~1.5–2.5 GB installed + 0.5 GB cached installer inside the repo's `.cache/`.

## Step 7 — NSIS (already installed)

- `makensis` 3.13 at `C:\Program Files (x86)\NSIS`; no action.
- Needed only for `qgc-package`.
- If reinstalling: https://nsis.sourceforge.io/Download

## Step 8 — Optional tools

| Tool | When | Link |
|---|---|---|
| ccache | Faster rebuilds; QGC auto-detects | https://ccache.dev/download.html (or `winget install ccache`) |
| Vulkan SDK | Only to avoid the CPM Vulkan-Headers download | https://vulkan.lunarg.com/sdk/home |
| Qt Creator | IDE alternative to CLI | Included in Qt installer if selected |
| Git | Already 2.50.1 | https://git-scm.com/download/win |

## Step 9 — Configure and build (after approval only)

Open **x64 Native Tools Command Prompt for VS 2026**, then:

```bat
cd C:\dev\qgc\qgroundcontrol-vega
set QT_ROOT_DIR=C:\Qt\6.12.0\msvc2022_64

REM Debug build with tests (default CI-equivalent kit)
cmake --preset Windows-debug
cmake --build --preset Windows-debug --parallel 8

REM Release build
cmake --preset Windows
cmake --build --preset Windows --parallel 8

REM Installer (optional, needs NSIS)
cmake --build build\Windows --target qgc-package
```

Or with the repo tooling (after Step 5):

```bat
just configure
just build
just run
```

If MSVC 14.51 warnings fail the build (R1):

```bat
cmake --preset Windows-debug -DQGC_ENABLE_WERROR=OFF
```

If disk is tight, disable GStreamer for the first build:

```bat
cmake --preset Windows-debug -DQGC_ENABLE_GST_VIDEOSTREAMING=OFF
```

## 4.1 Installation order and time

1. Free disk space (Step 0) — do first.
2. CMake 4.4.2 (Step 2) — 2 min.
3. uv (Step 3) — 2 min.
4. Qt 6.12.0 (Step 4) — 10–30 min download/install.
5. Python venv + `just` (Step 5) — 2–5 min.
6. Configure (Step 9) — downloads GStreamer + CPM deps, 10–30 min.
7. Build — 20–60 min Debug on 8 cores.

## 4.2 Disk budget (estimates)

| Item | Size |
|---|---|
| Qt 6.12.0 kit + modules | ~3.5 GB (+0.4 GB downloads) |
| CMake 4.4.2 | ~0.2 GB |
| uv + Python 3.12 + `tools/.venv` | ~0.5 GB |
| GStreamer SDK + cached installer | ~2.0–3.0 GB |
| **Dependencies subtotal** | **~6.5–7.5 GB** |
| QGC Debug build tree (tests enabled) | ~12–18 GB |
| QGC Release build tree (if also built) | ~6–10 GB |
| ccache (5 GB cap) + moccache (1 GB cap) | up to 6 GB |
| **Total for one Debug build + caches** | **~25–31 GB** |
| **Total for Debug + Release + caches** | **~32–40 GB** |

Reference point from this repo: CI's Windows builder needs a 130 GB volume and leaves "about 55 GiB for the build" (`.github/ci-notes/runners.md`).

With **34.87 GB free**, one Debug build is feasible but leaves only a few GB; Debug + Release will not fit. **Free at least 15 GB (target ≥ 50 GB free)** before starting.

---

## 5. Answer to the five questions

**1. Can this exact QGC source be built on this machine?**
**Yes.** The hardware (8C/16T, 16 GB RAM) and the installed VS 2026 C++ toolchain are sufficient, and Qt 6.12 officially supports MSVC 2026. Successful build requires installing Qt 6.12.0 (exact), CMake 4.4.2, uv, and the `just` tooling; GStreamer installs automatically at configure time. Disk headroom is the only real constraint.

**2. Which dependencies are missing?**
- **Qt 6.12.0** (`win64_msvc2022_64` kit + all 14 add-on modules) — entirely absent.
- **CMake 4.4.2** — absent.
- **uv (≥ 0.12.8)** — absent.
- **just (1.55.1)** — absent (installs into `tools/.venv`).
- **GStreamer 1.28.9 MSVC x86_64** — absent, but downloaded automatically by CMake.
- Optional: ccache, Vulkan SDK (not required).

Already present and adequate: Git 2.50.1 (+ `sh`), Ninja 1.13.2, VS 2026 Community 18.7.3 / MSVC 14.51 (v145), Windows SDK 10.0.26100, NSIS 3.13, Python 3.12.

**3. What must be installed?**
Install, in order: CMake 4.4.2 → uv ≥ 0.12.8 → Qt 6.12.0 MSVC 2022 64-bit kit with all Additional Libraries at `C:\Qt` → run `uv run --frozen --project tools python tools/setup/install_python.py dev` to create `tools/.venv` and `just`. GStreamer 1.28.9 is installed by the first CMake configure (516 MB download). No VS 2022 installation is required; v143 is an optional fallback only.

**4. How much disk space should be freed?**
Free **at least 15 GB** (raising C: from 34.87 GB to ~50 GB). Free **20–25 GB** if you want Debug and Release builds, ccache, and the NSIS installer side by side. Note that the previously reported D: volume no longer exists; C: is the only usable volume.

**5. Which compiler and Qt versions should be used?**
- **Compiler:** the installed **MSVC 14.51 / v145 from Visual Studio 2026** (x64), invoked from the _x64 Native Tools Command Prompt for VS 2026_. Qt 6.12 lists MSVC 2026 as supported, and MSVC 14.50+ preserves binary compatibility with the v143-built Qt libraries. If `-Werror` causes failures, configure with `-DQGC_ENABLE_WERROR=OFF`, or add the optional **v143** toolset (~2.5–3.5 GB).
- **Qt:** **6.12.0 only** — kit **MSVC 2022 64-bit** (`win64_msvc2022_64`), installed at `C:\Qt\6.12.0\msvc2022_64`. Do not use 6.11.x or 6.12.1+; the source pins `6.12.0...6.12.0`.
- **Build tools:** CMake **4.4.2** (≥ 3.28 minimum) and Ninja **1.13.2** (already installed), matching CI.

---

**Status: audit and plan complete. No software was installed and no repository state was modified. Awaiting approval before executing Phase 4.**
