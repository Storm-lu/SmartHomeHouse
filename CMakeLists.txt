cmake_minimum_required(VERSION 3.21)
project(SmartHomeHouse LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
find_package(Qt6 6.5 REQUIRED COMPONENTS Quick Quick3D QuickControls2)
qt_standard_project_setup(REQUIRES 6.5)
qt_add_executable(SmartHomeHouse
	${CMAKE_CURRENT_SOURCE_DIR}/app/main.cpp
	${CMAKE_CURRENT_SOURCE_DIR}/app/AppBootstrap.cpp
	${CMAKE_CURRENT_SOURCE_DIR}/app/AppBootstrap.h

	${CMAKE_CURRENT_SOURCE_DIR}/core/devices/base/Device.h
	${CMAKE_CURRENT_SOURCE_DIR}/core/devices/base/Device.cpp

	${CMAKE_CURRENT_SOURCE_DIR}/core/devices/lighting/Light.h
	${CMAKE_CURRENT_SOURCE_DIR}/core/devices/lighting/Light.cpp)
set_source_files_properties(
	${CMAKE_CURRENT_SOURCE_DIR}/qml/Main.qml PROPERTIES QT_RESOURCE_ALIAS Main.qml)
set_source_files_properties(
	${CMAKE_CURRENT_SOURCE_DIR}/qml/Splash.qml PROPERTIES QT_RESOURCE_ALIAS Splash.qml)
set_source_files_properties(
	${CMAKE_CURRENT_SOURCE_DIR}/qml/house.js PROPERTIES QT_RESOURCE_ALIAS house.js)
qt_add_qml_module(SmartHomeHouse URI SmartHomeHouse VERSION 1.0
	QML_FILES
		${CMAKE_CURRENT_SOURCE_DIR}/qml/Main.qml
		${CMAKE_CURRENT_SOURCE_DIR}/qml/Splash.qml
		${CMAKE_CURRENT_SOURCE_DIR}/qml/house.js)
target_link_libraries(SmartHomeHouse PRIVATE Qt6::Quick Qt6::Quick3D Qt6::QuickControls2)
