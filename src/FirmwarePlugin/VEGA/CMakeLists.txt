if(NOT QGC_DISABLE_VEGA_PLUGIN_FACTORY)
    target_sources(
        ${CMAKE_PROJECT_NAME}
        PRIVATE
            VEGAFirmwarePluginFactory.cc
            VEGAFirmwarePluginFactory.h
    )
endif()

target_sources(
    ${CMAKE_PROJECT_NAME}
    PRIVATE
        VEGAFirmwarePlugin.cc
        VEGAFirmwarePlugin.h
        VEGAParameterMetaData.cc
        VEGAParameterMetaData.h
)

target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})

qt_add_resources(
    ${CMAKE_PROJECT_NAME} firmware_plugin_vega_resource
    PREFIX "/FirmwarePlugin/VEGA"
    FILES
        VEGAParameterFactMetaData.json
)
