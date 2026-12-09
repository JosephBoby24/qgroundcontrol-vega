# ----------------------------------------------------------------------------
# QGroundControl Windows Platform Configuration
# ----------------------------------------------------------------------------

if(NOT WIN32)
    message(FATAL_ERROR "QGC: Invalid Platform: Windows.cmake included but platform is not Windows")
endif()

# ----------------------------------------------------------------------------
# Windows-Specific Definitions
# ----------------------------------------------------------------------------
target_compile_definitions(
    ${CMAKE_PROJECT_NAME}
    PRIVATE
        _USE_MATH_DEFINES # Enable M_PI and other math constants
        NOMINMAX # Prevent min/max macro conflicts
        WIN32_LEAN_AND_MEAN # Reduce Windows.h bloat
        _CRT_SECURE_NO_WARNINGS # Disable warnings for unsafe C functions
)

if(MSVC)
    target_compile_options(
        ${CMAKE_PROJECT_NAME} PRIVATE
        /bigobj
        /Zc:preprocessor
    )
endif()

# ----------------------------------------------------------------------------
# Windows Executable Configuration
# ----------------------------------------------------------------------------
if(COMMAND _qt_internal_generate_win32_rc_file)
    set_target_properties(
        ${CMAKE_PROJECT_NAME}
        PROPERTIES
            QT_TARGET_COMPANY_NAME "${QGC_ORG_NAME}"
            QT_TARGET_DESCRIPTION "${QGC_APP_DISPLAY_NAME}"
            QT_TARGET_VERSION "${CMAKE_PROJECT_VERSION}"
            QT_TARGET_COPYRIGHT "${QGC_APP_COPYRIGHT}"
            QT_TARGET_PRODUCT_NAME "${QGC_APP_DISPLAY_NAME}"
            # QT_TARGET_COMMENTS: ${QGC_QT_TARGET_COMMENTS}
            # QT_TARGET_ORIGINAL_FILENAME: ${QGC_QT_TARGET_ORIGINAL_FILENAME}
            # QT_TARGET_TRADEMARKS: ${QGC_QT_TARGET_TRADEMARKS}
            # QT_TARGET_INTERNALNAME: ${QGC_QT_TARGET_INTERNALNAME}
            QT_TARGET_RC_ICONS "${QGC_WINDOWS_ICON_PATH}"
    )
    _qt_internal_generate_win32_rc_file(${CMAKE_PROJECT_NAME})
elseif(EXISTS "${QGC_WINDOWS_RESOURCE_FILE_PATH}")
    target_sources(
        ${CMAKE_PROJECT_NAME}
        PRIVATE
            "${QGC_WINDOWS_RESOURCE_FILE_PATH}"
    )
    set_target_properties(
        ${CMAKE_PROJECT_NAME}
        PROPERTIES
            QT_TARGET_WINDOWS_RC_FILE "${QGC_WINDOWS_RESOURCE_FILE_PATH}"
    )
elseif(EXISTS "${CMAKE_SOURCE_DIR}/deploy/windows/QGroundControl.rc.in")
    configure_file(
        "${CMAKE_SOURCE_DIR}/deploy/windows/QGroundControl.rc.in" "${CMAKE_BINARY_DIR}/QGroundControl.rc" @ONLY
    )
    target_sources(
        ${CMAKE_PROJECT_NAME}
        PRIVATE
            "${CMAKE_BINARY_DIR}/QGroundControl.rc"
    )
else()
    message(WARNING "QGC: No Windows resource file found")
endif()

# Qt embeds a generated application manifest whose assembly identity otherwise is com.yourcompany.<target>.
set_target_properties(
    ${CMAKE_PROJECT_NAME}
    PROPERTIES
        QT_WINDOWS_APP_PROJECT_IDENTIFIER "${QGC_PACKAGE_NAME}"
)

option(QGC_WINDOWS_DEPLOY_BUILD_DIR "Deploy Qt and runtime DLLs next to the Windows build output after linking" ON)

# _qgc_windows_configure_runtime_deployment()
# Registers a deferred post-build deployment command (matching Debug/Release via windeployqt)
# and stages required non-GPL GStreamer runtime libraries beside QGroundControl.exe.
function(_qgc_windows_configure_runtime_deployment)
    if(NOT QGC_WINDOWS_DEPLOY_BUILD_DIR OR CMAKE_CROSSCOMPILING)
        return()
    endif()

    if(TARGET Qt6::windeployqt)
        set(_windeployqt_path "$<TARGET_FILE:Qt6::windeployqt>")
    elseif(WINDEPLOYQT_EXECUTABLE)
        set(_windeployqt_path "${WINDEPLOYQT_EXECUTABLE}")
    else()
        message(WARNING "QGC: windeployqt not found; skipping post-build Windows runtime deployment")
        return()
    endif()

    set(_gst_args "")
    if(QGC_ENABLE_GST_VIDEOSTREAMING
       AND DEFINED QGC_GST_RESOLVED_ROOT
       AND EXISTS "${QGC_GST_RESOLVED_ROOT}"
    )
        set(_gst_manifest "${CMAKE_BINARY_DIR}/QgcWindowsGStreamerManifest.cmake")
        set(_gst_plugins "")
        if(DEFINED QGC_GST_SHIPPED_PLUGINS)
            set(_gst_plugins ${QGC_GST_SHIPPED_PLUGINS})
        endif()
        set(_gst_test_plugins "")
        foreach(_test_plugin IN ITEMS videotestsrc mpegtsmux)
            set(_test_plugin_path "${QGC_GST_RESOLVED_ROOT}/lib/gstreamer-1.0/gst${_test_plugin}.dll")
            if(EXISTS "${_test_plugin_path}")
                list(APPEND _gst_test_plugins "${_test_plugin_path}")
            endif()
        endforeach()
        file(WRITE "${_gst_manifest}" "set(QGC_DEPLOY_GST_PLUGINS \"${_gst_plugins}\")\n"
                                      "set(QGC_DEPLOY_GST_TEST_PLUGINS \"${_gst_test_plugins}\")\n"
        )
        set(_gst_args
            "-DGST_ROOT=${QGC_GST_RESOLVED_ROOT}" "-DGST_POLICY=${CMAKE_SOURCE_DIR}/cmake/GStreamer/PluginPolicy.cmake"
            "-DGST_MANIFEST=${_gst_manifest}" "-DBUILD_TESTING=${QGC_BUILD_TESTING}"
        )
    endif()

    add_custom_command(
        TARGET ${CMAKE_PROJECT_NAME}
        POST_BUILD
        COMMAND
            "${CMAKE_COMMAND}" "-DAPP=$<TARGET_FILE:${CMAKE_PROJECT_NAME}>" "-DWINDEPLOYQT=${_windeployqt_path}"
            "-DCONFIG=$<CONFIG>" "-DQML_DIR=${CMAKE_SOURCE_DIR}/src" ${_gst_args} -P
            "${CMAKE_SOURCE_DIR}/cmake/platform/DeployWindowsRuntime.cmake"
        COMMENT "Deploying Qt ($<CONFIG>) and runtime dependencies for ${CMAKE_PROJECT_NAME}"
        COMMAND_EXPAND_LISTS VERBATIM
    )
endfunction()

cmake_language(DEFER DIRECTORY "${CMAKE_SOURCE_DIR}" CALL _qgc_windows_configure_runtime_deployment)

if(MSVC)
    # qt_add_win_app_sdk(${CMAKE_PROJECT_NAME} PRIVATE)
endif()

message(STATUS "QGC: Windows platform configuration applied")
