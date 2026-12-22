cmake_minimum_required(VERSION 3.16)
project(NopteCam VERSION 0.1 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

include(GNUInstallDirs)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Quick Multimedia QuickControls2)

set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)
set(CMAKE_AUTOUIC ON)

add_executable(NopteCamApp WIN32
    src/main.cpp
)

set_source_files_properties(Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

qt_add_qml_module(NopteCamApp
    URI "NopteCam"
    VERSION 1.0
    QML_FILES
        Main.qml
        AppButton.qml
        AppToolTip.qml
        SelectorBox.qml
        TimerButton.qml
        CountdownOverlay.qml
        SideMenu.qml
        RecordingControls.qml
        Theme.qml
        FlashOverlay.qml
        ToastBanner.qml
        GridOverlay.qml
        ToggleRow.qml
        AudioMeterBar.qml
        FolderRow.qml
        SliderRow.qml
    RESOURCES
        resources/icons/app-icon.svg
        resources/icons/image-icon.svg
        resources/icons/video-icon.svg
        resources/icons/camera-icon.svg
        resources/icons/eye-open.svg
        resources/icons/eye-off.svg
        resources/icons/mic-on.svg
        resources/icons/mic-off.svg
        resources/icons/timer-icon.svg
        resources/icons/flash.svg
        resources/icons/flash-off.svg
    SOURCES
        src/VideoFixer.h
        src/VideoFixer.cpp
        src/AudioLevelMonitor.h
        src/AudioLevelMonitor.cpp
        src/StorageHelper.h
        src/StorageHelper.cpp
)

target_link_libraries(NopteCamApp PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Quick
    Qt6::Multimedia
    Qt6::QuickControls2
)

target_include_directories(NopteCamApp PRIVATE src)

install(TARGETS NopteCamApp
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

if(UNIX AND NOT APPLE)
    install(FILES resources/noptecam.desktop
        DESTINATION ${CMAKE_INSTALL_DATADIR}/applications
    )
    install(FILES resources/icons/app-icon.svg
        DESTINATION ${CMAKE_INSTALL_DATADIR}/icons/hicolor/scalable/apps
        RENAME noptecam.svg
    )
endif()


