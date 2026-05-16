cmake_minimum_required(VERSION 3.16)
project(DimensionalDiffractionProblem LANGUAGES CXX)

include(qt.cmake)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(QT NAMES Qt6 Qt5 REQUIRED COMPONENTS Core Widgets Charts)
find_package(Qt${QT_VERSION_MAJOR}
    COMPONENTS
        Quick
        Widgets
        Charts
        Concurrent
        QuickControls2
)

find_package(OpenMP COMPONENTS CXX)
if(NOT OpenMP_CXX_FOUND AND MSVC)
    message(STATUS "OpenMP CXX not found by find_package, using manual fallback for MSVC")
    if(NOT TARGET OpenMP::OpenMP_CXX)
        add_library(OpenMP::OpenMP_CXX INTERFACE IMPORTED)
        set_target_properties(OpenMP::OpenMP_CXX PROPERTIES
            INTERFACE_COMPILE_OPTIONS "/openmp"
        )
    endif()
    set(OpenMP_CXX_FOUND TRUE)
endif()

if(NOT OpenMP_CXX_FOUND)
    message(FATAL_ERROR "Could NOT find OpenMP")
endif()

qt_standard_project_setup()

set(PROJECT_SOURCES
    main.cpp
    OneDim/DiffractionSolver.h
    OneDim/DiffractionSolver.cpp
    TwoDim/TwoDimensionalDiffractionSolver.h
    TwoDim/TwoDimensionalDiffractionSolver.cpp
    TwoDim/HeatmapImageProvider.h
    TwoDim/HeatmapImageProvider.cpp
)

# Windows .exe icon (only if app_icon.ico exists next to app_icon.rc)
if(WIN32 AND EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/icons/app_icon.ico")
    list(APPEND PROJECT_SOURCES icons/app_icon.rc)
endif()

if(QT_VERSION VERSION_LESS 5.15)
    qt5_add_resources(PROJECT_SOURCES qml.qrc)
elseif(QT_VERSION VERSION_LESS 6.2)
    qt_add_resources(PROJECT_SOURCES qml.qrc)
endif()

qt_add_executable(${PROJECT_NAME} ${PROJECT_SOURCES})

if(QT_VERSION VERSION_GREATER_EQUAL 6.2)
    qt_add_qml_module(${PROJECT_NAME}
        URI dimensionaldiffractionproblem
        VERSION 1.0
        RESOURCE_PREFIX "/qt/qml/"
        QML_FILES
            main.qml
            OneDim/OneDimMain.qml
            OneDim/OneDimParametersDialog.qml
            OneDim/OneDimConvergencePlotDialog.qml
            TwoDim/TwoDimMain.qml
            TwoDim/TwoDimParametersDialog.qml
            TwoDim/ErrorMetricsDialog.qml
            TwoDim/ConvergencePlotDialog.qml
        RESOURCES
            icons/app_icon.svg
    )
endif()

set_target_properties(${PROJECT_NAME}
    PROPERTIES
        WIN32_EXECUTABLE TRUE
)

target_link_libraries(${PROJECT_NAME}
    PUBLIC
        Qt::Quick
        Qt::Widgets
        Qt::Charts
        Qt::Concurrent
        Qt::QuickControls2
        OpenMP::OpenMP_CXX
)


if(Qt6_FOUND)
    qt_import_qml_plugins(${PROJECT_NAME})
endif()
