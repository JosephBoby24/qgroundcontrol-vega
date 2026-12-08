target_sources(
    QGCUnitTests
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/VEGAPluginTest.cc
        ${CMAKE_CURRENT_SOURCE_DIR}/VEGAPluginTest.h
)

target_include_directories(
    QGCUnitTests
    PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}
        ${CMAKE_SOURCE_DIR}/src/AutoPilotPlugins
        ${CMAKE_SOURCE_DIR}/src/AutoPilotPlugins/VEGA
        ${CMAKE_SOURCE_DIR}/src/FirmwarePlugin/VEGA
)
