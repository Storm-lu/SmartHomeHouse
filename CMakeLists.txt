cmake_minimum_required(VERSION 3.21)
project(SmartHomeHouse LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick Quick3D QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)
qt_add_executable(SmartHomeHouse main.cpp)
qt_add_qml_module(SmartHomeHouse URI SmartHomeHouse VERSION 1.0 QML_FILES Main.qml house.js
Splash.qml)
target_link_libraries(SmartHomeHouse PRIVATE Qt6::Quick Qt6::Quick3D Qt6::QuickControls2)
