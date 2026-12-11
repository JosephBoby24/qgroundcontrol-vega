# VEGA ARIES QGroundControl — UI Redesign, Windows Release Build & GitHub Distribution Report

> **Historical snapshot (superseded):** describes the 52-parameter catalog at the time of writing. Current firmware and QGC expose 105 parameters; see ../VEGA_QGC_CLONE_VERIFICATION.md.

## 1. Summary

Completed the production UI redesign of the VEGA ARIES Vehicle Setup experience inside `C:\dev\qgc\qgroundcontrol-vega` (`master`), configured Windows x64 application display branding and NSIS packaging with optional desktop shortcut support, built the standalone `Windows` x64 Release installer (`VEGA-QGroundControl-Setup-x64.exe`), verified scrubbed-environment Release execution and PE dependencies across all 243 bundled binaries, pushed the changes to GitHub (`origin/master`), and published the verified installer and SHA-256 checksum on GitHub Releases under tag `v5.2.0-vega.1`.

## 2. UI Improvements

### Shared VEGA Design System & Status Treatments
- **`src/AutoPilotPlugins/VEGA/VEGATheme.qml`**: Imported `QGroundControl.Controls` so `ScreenTools` metrics evaluate cleanly across all VEGA QML views; centralized typography colors (`textPrimary`, `textSecondary`, `muted`), borders (`borderSubtle`, `borderDivider`, `borderStrong`), subtle selection surfaces (`selectionSubtle: "#162432"`), padding/spacing tokens, two-column breakpoints (`twoColBreakpoint`, `subgridBreakpoint`), and semantic rectangular tag fill/border helpers (`stateBgColor`, `stateBorderColor`).
- **`src/AutoPilotPlugins/VEGA/VEGAStatusBadge.qml`**: Removed all decorative circular status dots completely and replaced them with restrained bordered uppercase tags (`radius: 2`, `Layout.minimumWidth: implicitWidth`, `Layout.preferredWidth: implicitWidth`) so status tags (`CONNECTED`, `ARIES020`, `LIVE`, `AVAILABLE`, `NOT DETECTED`, `UNSUPPORTED`, `NOT YET VERIFIED`) never clip (fixing `ARIES020` -> `ARIE` truncation).
- **`src/AutoPilotPlugins/VEGA/VEGAKeyValueRow.qml`**: Replaced squeezed `RowLayout` rows with aligned two-column `GridLayout` rows featuring wrapped value labels (`Text.ElideNone` when not eliding, hover `ToolTip` on long/truncated values), optional bottom hairline dividers, separated secondary source/detail labels, and fixed `Layout.preferredWidth: _labelWidth` so Qt Quick Layouts never hits recursive rearrange loops.
- **`src/AutoPilotPlugins/VEGA/VEGAPhaseNoticeBanner.qml`**: Redesigned oversized warning banners into dark restrained engineering notices (`bgElevated`, 1px border, 2px left accent rule, uppercase tag box, wrapped body copy) while preserving the exact RAM-only technical warnings.
- **`src/AutoPilotPlugins/VEGA/VEGACard.qml`**, **`VEGAPageHeader.qml`**, **`VEGAPageShell.qml`**, **`VEGAParamRowEditor.qml`**: Unified card headers (`badgeObjectName` support, `Text.WordWrap`), page scrollbars (`ScrollBar.AsNeeded`, `StopAtBounds`), and parameter row dividers.

### Vehicle Setup Pages & Layout Fixes
- **`src/AutoPilotPlugins/VEGA/VEGAVehicleConfigView.qml`**: Refined left navigation rail (`23.5 * defaultFontPixelWidth` so `Flight Intelligence` displays without truncation), slate selection fill with 3px accent bar, hairline separator, preserved `vegaConfig_root`, `vegaConfig_navFlickable`, all navigation `objectName`s, and `/qmlimages/MotorComponentIcon.svg`.
- **`src/AutoPilotPlugins/VEGA/VEGASummaryPage.qml`**: Reorganized `Vehicle` (`Platform`, `Vehicle type`, `Firmware`, `MAVLink capabilities`, `Connection`, `Configured frame (RAM)`, `Parameter storage (RAM-only)`), unified all 6 `Live Telemetry` rows on `VEGAKeyValueRow`, rebuilt `Hardware and Subsystems` as an equal-height responsive 2-column/1-column grid with zero dots, wrapped `Unsupported Firmware Actions` in `Flow`, and preserved all `vegaSummary_*` `objectName`s and exact RAM-only warning wording.
- **`src/AutoPilotPlugins/VEGA/VEGASensorsPage.qml`**: Assigned explicit proportional `Layout.preferredWidth` (`28 * defaultFontPixelWidth` and `44 * defaultFontPixelWidth` with `Layout.minimumWidth: 0`) in two-column mode so the `Live Sensor Telemetry` card is never starved horizontally by `GridLayout`.
- **Remaining VEGA Setup Pages**: Applied unified tokens, `Flow` button groups (preventing narrow-window overflow), hairline dividers, aligned key/value rows, and zero-dot tags across `VEGAFramePage.qml`, `VEGARadioPage.qml`, `VEGAFlightModesPage.qml`, `VEGAPowerPage.qml`, `VEGAMotorsPage.qml`, `VEGASafetyPage.qml`, `VEGATuningPage.qml`, `VEGAFirmwarePage.qml`, `VEGAParametersPage.qml`, `VEGAFlightOpsPage.qml`, and `VEGAFlightIntelligencePage.qml`.

## 3. Windows Branding & NSIS Packaging Changes

- **`src/QGCApplication.cc`**: Kept `QCoreApplication::applicationName()` as `QGroundControl` (preserving QSettings, `RunGuard`, and unit tests) while setting `setApplicationDisplayName(QStringLiteral("%1 (VEGA ARIES)").arg(applicationName))` outside unit tests, producing desktop window title `QGroundControl (VEGA ARIES)` in Release (`QGC_STABLE_BUILD=ON`).
- **`cmake/CustomOptions.cmake`** & **`cmake/platform/Windows.cmake`**: Added `QGC_APP_DISPLAY_NAME` (`"QGroundControl (VEGA ARIES)"`) and wired PE `QT_TARGET_PRODUCT_NAME` / `QT_TARGET_DESCRIPTION` to `"QGroundControl (VEGA ARIES)"` while keeping `QGroundControl.exe` filename, icon, and MAVLink/QGC identity intact.
- **`cmake/install/CPack/CreateCPackNSIS.cmake`**: Added optional `QGC_WINDOWS_INSTALLER_FILE_NAME` override (defaulting to upstream `QGroundControl-installer-<arch>` when unset so upstream packaging contract tests remain intact), set NSIS display/package branding via `_qgc_nsis_display_name`, enabled `CPACK_NSIS_MODIFY_PATH ON` so CPack's Install Options page displays the optional Desktop shortcut checkbox (`InstallOptions` Field 5, defaulting PATH modification to `"Do not add to PATH"`), added `${If} $INSTALL_DESKTOP == "1"` Desktop shortcut creation and uninstall cleanup, and enabled Finish-page launch (`!define MUI_FINISHPAGE_RUN "$INSTDIR\bin\QGroundControl.exe"`).
- **`cmake/presets/Windows.json`**: Configured the `Windows` x64 Release preset with `QGC_STABLE_BUILD="ON"` and `QGC_WINDOWS_INSTALLER_FILE_NAME="VEGA-QGroundControl-Setup-x64"`.

## 4. Files Changed

### Commit `f5fab30f3a0adf155b208587530d2c9f8639f9f7` (tagged `v5.2.0-vega.1`, 27 files)
- `cmake/CustomOptions.cmake`
- `cmake/install/CPack/CreateCPackNSIS.cmake`
- `cmake/platform/Windows.cmake`
- `cmake/presets/Windows.json`
- `src/QGCApplication.cc`
- `src/AutoPilotPlugins/VEGA/VEGACard.qml`
- `src/AutoPilotPlugins/VEGA/VEGAFirmwarePage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAFlightIntelligencePage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAFlightModesPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAFlightOpsPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAFramePage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAKeyValueRow.qml`
- `src/AutoPilotPlugins/VEGA/VEGAMotorsPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAPageHeader.qml`
- `src/AutoPilotPlugins/VEGA/VEGAPageShell.qml`
- `src/AutoPilotPlugins/VEGA/VEGAParamRowEditor.qml`
- `src/AutoPilotPlugins/VEGA/VEGAParametersPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAPhaseNoticeBanner.qml`
- `src/AutoPilotPlugins/VEGA/VEGAPowerPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGARadioPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGASafetyPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGASensorsPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAStatusBadge.qml`
- `src/AutoPilotPlugins/VEGA/VEGASummaryPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGATheme.qml`
- `src/AutoPilotPlugins/VEGA/VEGATuningPage.qml`
- `src/AutoPilotPlugins/VEGA/VEGAVehicleConfigView.qml`

### Documentation & Release Distribution Commit (`master`)
- `docs/VEGA_WINDOWS_RELEASE.md` (created)
- `docs/VEGA_UI_AND_WINDOWS_RELEASE_REPORT.md` (created)
- `README.md` (added VEGA ARIES Windows installer download links)

## 5. Build, Lint & Regression Results (Final Code)

### Formatting, QML Lint & Packaging Contracts
| Check | Result | Notes |
|---|---|---|
| `prek` (`cmake-presets-schema`, `check-json`, `trailing-whitespace`, `end-of-file-fixer`, `mixed-line-ending`) | **Passed** (`exit 0`) | Executed on all modified C++/CMake/QML files |
| `clang-format --lines=118:126 --dry-run --Werror src/QGCApplication.cc` & `git-clang-format --diff HEAD` | **Passed** (`exit 0`) | Modified C++ lines formatted cleanly |
| `cmake --build build/Windows-debug --target AutoPilotPluginsVEGAModule_qmllint` | **Passed** (`exit 0`) | Zero `[syntax]` errors across all 22 QML files (`Unqualified access` notices only) |
| `pytest tools/tests/ci/contracts/test_native_packaging_contract.py tools/tests/ci/contracts/test_cmake_presets.py -k "nsis or windows or schema or configure_presets"` | **Passed** (`3 passed, 19 deselected`, `3.26s`) | Windows NSIS + Windows preset contract checks passed (`19` deselected + POSIX/macOS/Linux-only contract tests excluded on Windows host; earlier full run of all `25` items had `17 passed, 8 failed` on non-Windows host checks `os.getuid()`, `macos_dmg`, `IFW`/`Bundle`/`productbuild`, and `Linux-sanitizers`) |

### Debug Build & Automated Tests (`Windows-debug`, `WERROR=ON`, MSVC `14.51`, Qt `6.12.0`)
| Target / Test | Result | Exact Details |
|---|---|---|
| `cmake --build --preset Windows-debug --parallel 8` | **Passed** (`exit 0`) | Built cleanly with `WERROR` enabled and Qt6 Debug deployment |
| `VEGAVehicleConfigUITest` (`--onscreen`, `QT_QPA_PLATFORM=windows`, `QSG_RHI_BACKEND=d3d11`) | **Passed** (`9/9`, `0` failures, `0` errors, `0` skipped, `102.727s`) | All 11+2 VEGA sections, generic fallback, parameter browser/filter, Frame RAM write, Phase 3/4/5 UI checks; note default CTest `offscreen`/`software` runner hits Qt `6.12.0` `QQuick3DViewport` crash (`0xc0000409`) |
| `VEGAPluginTest` (JUnit XML, final code) | **Passed** (`18/18`, `0` failures, `0` errors, `0` skipped, `28.387s`) | Wire encoding, 52-param metadata consistency, read/write lifecycle, Phase 3/4/5 backend; note one earlier CTest run hit an intermittent baseline failure in `VEGAPluginTest` (also seen before edits at baseline `dcfcf2205`) |
| `ParameterManagerTest.1` / `.2` / `.3` | **Passed** (`25.49s` / `27.63s` / `21.52s`) | CTest on final code |
| `FirmwarePluginTest` | **Passed** (`0.66s`) | CTest on final code |
| `GenericFirmwareCommandFallbackTest` | **Passed** (`1.12s`) | CTest on final code |
| `VehicleLinkManagerTest` | **Passed** (`19.87s`) | CTest on final code |
| `VehicleReadinessTest` | **Passed** (`0.64s`) | CTest on final code |
| `build/Windows-debug/Debug/QGroundControl.exe --simple-boot-test --allow-multiple` | **Passed** (`exit 0`) | Clean initialization and shutdown |
| Live Debug desktop launch | **Passed** | Window title confirmed `'QGroundControl Daily (VEGA ARIES)'` |

### Release Build, PE Dependency Audit & Installer Packaging (`Windows` preset, tag `v5.2.0-vega.1`)
| Check | Result | Exact Details |
|---|---|---|
| `cmake --preset Windows` + `cmake --build --preset Windows --parallel 8` | **Passed** (`exit 0`, `16m49s`) | Release, IPO/LTO enabled, `QGC_ENABLE_WERROR=ON`, `QGC_STABLE_BUILD=ON`, `QGC_BUILD_TESTING=OFF` |
| PE VersionInfo (`build/Windows/Release/QGroundControl.exe`) | **Verified** | `ProductName`: `QGroundControl (VEGA ARIES)`, `FileDescription`: `QGroundControl (VEGA ARIES)`, `ProductVersion` / `FileVersion`: `5.2.0.0` |
| `cmake --install build/Windows --config Release --component Runtime --prefix C:/.../staging` | **Passed** | Staged Qt6 Release runtime, MSVC CRT, and 27 GStreamer `1.28.9` LGPL plugins verified |
| `tools/ci/packaging/pe_dependency_audit.py --install-dir build/Windows/staging` & CPack payload copy (`C:\Temp\VEGA-QGC-CleanStage`) | **Passed** (`exit 0`) | `All imports of 243 files resolve to the install or to Windows` |
| `tools/ci/packaging/verify_executable.py --binary-path build/Windows/Release/QGroundControl.exe --build-dir build/Windows --type exe` | **Passed** (`exit 0`, `8.7s`) | Boot test + GStreamer self-test (`27 bundled plugins`, `GTlsBackendOpenssl`, `d3d11h264dec`) |
| `cmake --build build/Windows --target qgc-package` | **Passed** (`exit 0`) | Generated `build/Windows/VEGA-QGroundControl-Setup-x64.exe` and `.sha256` via NSIS `3.13` |
| Scrubbed-environment Release execution (`C:\Temp\VEGA-QGC-CleanStage\bin\QGroundControl.exe`, `PATH` stripped to Windows system dirs, Qt/MSVC/repo env vars cleared) | **Passed** (`exit 0`) | `--simple-boot-test --allow-multiple --clear-cache` returned `0`; live GUI window opened with title `QGroundControl (VEGA ARIES)` |
| Elevated UAC NSIS installer/uninstaller runtime execution | **Blocked / Not executed** | Non-elevated agent shell (`IsAdmin=False`) cannot approve `RequestExecutionLevel admin` UAC prompts unattended (`Start-Process` returned `InvalidOperationException`); Start Menu, optional `$DESKTOP` (`$INSTALL_DESKTOP == "1"`), Finish-page run (`$INSTDIR\bin\QGroundControl.exe`), `DisplayName`, and Uninstall logic were verified in the generated `project.nsi` |

## 6. Release Artifact & GitHub Publication

- **Installer Local Path**: `C:\dev\qgc\qgroundcontrol-vega\build\Windows\VEGA-QGroundControl-Setup-x64.exe`
- **Installer Size**: `108,619,016` bytes (`~103.59 MiB`)
- **SHA-256 Checksum**: `e22188600d40e751e6f153b0f223b97ead00df6c4b9927a9febee246989a3959`
- **Checksum File**: `C:\dev\qgc\qgroundcontrol-vega\build\Windows\VEGA-QGroundControl-Setup-x64.exe.sha256` (`101` bytes)
- **Source Commit (`v5.2.0-vega.1` Release)**: `f5fab30f3a0adf155b208587530d2c9f8639f9f7`
- **Annotated Git Tag**: `v5.2.0-vega.1` (`0bf4e0c811e197e3a34b68bc902068e3d43bbeb6`)
- **GitHub Release URL**: <https://github.com/dennis-sabu/qgroundcontrol-vega/releases/tag/v5.2.0-vega.1>
- **Published Asset Download URLs (HTTP 200 verified)**:
  - <https://github.com/dennis-sabu/qgroundcontrol-vega/releases/download/v5.2.0-vega.1/VEGA-QGroundControl-Setup-x64.exe> (`108,619,016` bytes, `state=uploaded`)
  - <https://github.com/dennis-sabu/qgroundcontrol-vega/releases/download/v5.2.0-vega.1/VEGA-QGroundControl-Setup-x64.exe.sha256> (`101` bytes, `state=uploaded`)

## 7. Remaining Limitations

1. **Interactive Elevated Windows Installer Run**: Double-clicking `VEGA-QGroundControl-Setup-x64.exe` on a clean end-user Windows 10/11 PC (approving the UAC prompt, confirming Start Menu/optional Desktop icon creation, launching post-install, and running Windows Apps & Features uninstallation) should be performed interactively since automated UAC elevation is unavailable in a non-elevated shell.
2. **Physical VEGA ARIES Hardware Validation**: Live USB/UART connection, real-board MAVLink `PARAM_VALUE`/`PARAM_SET` telemetry, and hardware sensor validation against a physical VEGA ARIES board have not been executed yet (verified via VEGA MockLink).
3. **Code Signing**: The installer and binaries are unsigned (users may click SmartScreen **More info -> Run anyway** unless signed with an Authenticode certificate).
4. **Disk Space Note**: Both `build/Windows-debug` and `build/Windows` Release caches remain preserved (`C:` drive had `~7.88 GiB` free after Release compilation and staging cleanup; clean unused build trees before starting another full build from scratch).
5. **External Firmware Repo**: `C:\dev\vega-aries-firmware-nidar-2026` was kept strictly untouched by QGC work.
