# Deploy matching Qt (Debug or Release) and non-GPL GStreamer runtime dependencies
# alongside QGroundControl.exe for direct Windows execution and testing.
#
# Usage:
#   cmake -DAPP=<path-to-exe> -DWINDEPLOYQT=<path-to-windeployqt> -DCONFIG=<Debug|Release|...>
#         -DQML_DIR=<path-to-src> [-DGST_ROOT=<gstreamer-root> -DGST_POLICY=<PluginPolicy.cmake>
#         -DGST_MANIFEST=<manifest.cmake> -DBUILD_TESTING=<ON|OFF>]
#         -P DeployWindowsRuntime.cmake

cmake_policy(VERSION 3.25)
if(POLICY CMP0207)
    cmake_policy(SET CMP0207 NEW)
endif()

if(NOT APP OR NOT EXISTS "${APP}")
    message(FATAL_ERROR "DeployWindowsRuntime: executable not found: '${APP}'")
endif()
if(NOT WINDEPLOYQT OR NOT EXISTS "${WINDEPLOYQT}")
    message(FATAL_ERROR "DeployWindowsRuntime: windeployqt executable not found: '${WINDEPLOYQT}'")
endif()
if(NOT QML_DIR OR NOT EXISTS "${QML_DIR}")
    message(FATAL_ERROR "DeployWindowsRuntime: QML directory not found: '${QML_DIR}'")
endif()

cmake_path(GET APP PARENT_PATH _app_dir)
cmake_path(GET _app_dir PARENT_PATH _bundle_root)

if(CONFIG STREQUAL "Debug")
    set(_deploy_mode "--debug")
else()
    set(_deploy_mode "--release")
endif()

# Run windeployqt with its own bin directory on PATH so it resolves DLLs and plugins
# exclusively from the matching Qt installation.
cmake_path(GET WINDEPLOYQT PARENT_PATH _qt_bin_dir)
cmake_path(NATIVE_PATH _qt_bin_dir _qt_bin_native)
set(ENV{PATH} "${_qt_bin_native};$ENV{PATH}")

execute_process(
    COMMAND "${WINDEPLOYQT}" "${_deploy_mode}" --qmldir "${QML_DIR}" --include-plugins qoffscreen --exclude-plugins
            qsqlmysql,qsqlpsql,qsqlodbc,qsqloci,qsqlibase,qsqlmimer "${APP}" RESULT_VARIABLE _windeployqt_rc
)
if(NOT _windeployqt_rc EQUAL 0)
    message(FATAL_ERROR "DeployWindowsRuntime: windeployqt (${_deploy_mode}) failed with code ${_windeployqt_rc}")
endif()

if(GST_ROOT AND EXISTS "${GST_ROOT}/bin")
    set(_gst_plugin_dest "${_bundle_root}/lib/gstreamer-1.0")
    set(_gst_gio_dest "${_bundle_root}/lib/gio/modules")
    set(_gst_scanner_dest "${_bundle_root}/libexec/gstreamer-1.0")
    file(MAKE_DIRECTORY "${_gst_plugin_dest}" "${_gst_gio_dest}" "${_gst_scanner_dest}")

    set(_runtime_modules "")
    if(GST_MANIFEST AND EXISTS "${GST_MANIFEST}")
        include("${GST_MANIFEST}")
    endif()
    if(BUILD_TESTING AND QGC_DEPLOY_GST_TEST_PLUGINS)
        list(APPEND QGC_DEPLOY_GST_PLUGINS ${QGC_DEPLOY_GST_TEST_PLUGINS})
    endif()
    list(REMOVE_DUPLICATES QGC_DEPLOY_GST_PLUGINS)

    foreach(_plugin IN LISTS QGC_DEPLOY_GST_PLUGINS)
        if(EXISTS "${_plugin}")
            cmake_path(GET _plugin FILENAME _plugin_name)
            set(_dest_file "${_gst_plugin_dest}/${_plugin_name}")
            configure_file("${_plugin}" "${_dest_file}" COPYONLY)
            list(APPEND _runtime_modules "${_dest_file}")
        endif()
    endforeach()

    file(GLOB _gio_modules "${GST_ROOT}/lib/gio/modules/*.dll")
    foreach(_mod IN LISTS _gio_modules)
        cmake_path(GET _mod FILENAME _mod_name)
        set(_dest_file "${_gst_gio_dest}/${_mod_name}")
        configure_file("${_mod}" "${_dest_file}" COPYONLY)
        list(APPEND _runtime_modules "${_dest_file}")
    endforeach()

    file(GLOB _libproxy_mods "${GST_ROOT}/lib/libproxy/*.dll")
    foreach(_mod IN LISTS _libproxy_mods)
        cmake_path(GET _mod FILENAME _mod_name)
        set(_dest_file "${_app_dir}/${_mod_name}")
        configure_file("${_mod}" "${_dest_file}" COPYONLY)
        list(APPEND _runtime_modules "${_dest_file}")
    endforeach()

    set(_runtime_exes "${APP}")
    set(_scanner_src "${GST_ROOT}/libexec/gstreamer-1.0/gst-plugin-scanner.exe")
    if(EXISTS "${_scanner_src}")
        set(_scanner_dest "${_gst_scanner_dest}/gst-plugin-scanner.exe")
        configure_file("${_scanner_src}" "${_scanner_dest}" COPYONLY)
        list(APPEND _runtime_exes "${_scanner_dest}")
    endif()

    string(REGEX REPLACE "([][.+*?^$()|\\\\])" "\\\\\\1" _gst_root_re "${GST_ROOT}")
    string(TOLOWER "${_gst_root_re}" _gst_root_lower_re)

    # cmakelang 0.6.13 predates file(GET_RUNTIME_DEPENDENCIES) form keywords.
    # cmake-lint: disable=E1126
    file(
        GET_RUNTIME_DEPENDENCIES
        RESOLVED_DEPENDENCIES_VAR
        _gst_deps
        UNRESOLVED_DEPENDENCIES_VAR
        _gst_unresolved
        EXECUTABLES
        ${_runtime_exes}
        MODULES
        ${_runtime_modules}
        DIRECTORIES
        "${GST_ROOT}/bin"
        "${GST_ROOT}/lib"
        "${GST_ROOT}/lib/libproxy"
        "${_app_dir}"
        PRE_EXCLUDE_REGEXES
        "^api-ms-"
        "^ext-ms-"
        "^(vcruntime|msvcp|concrt|ucrtbase)"
        POST_INCLUDE_REGEXES
        "^${_gst_root_re}/bin/"
        "^${_gst_root_lower_re}/bin/"
        POST_EXCLUDE_REGEXES
        ".*"
    )

    if(GST_POLICY AND EXISTS "${GST_POLICY}")
        include("${GST_POLICY}")
        qgc_gst_gpl_files(_gpl_files ${_gst_deps} ${_runtime_modules})
        if(_gpl_files)
            message(FATAL_ERROR "DeployWindowsRuntime: refusing to copy GPL GStreamer files: ${_gpl_files}")
        endif()
    endif()

    foreach(_dll IN LISTS _gst_deps)
        cmake_path(GET _dll FILENAME _dll_name)
        configure_file("${_dll}" "${_app_dir}/${_dll_name}" COPYONLY)
    endforeach()
endif()
