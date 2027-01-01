cmake_minimum_required(VERSION 3.21)
project(SmartHomeHouse VERSION 1.1.1 LANGUAGES CXX)
if(WIN32)
	enable_language(RC)
endif()
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
find_package(Qt6 6.9 REQUIRED COMPONENTS Quick Quick3D QuickControls2 Multimedia)
qt_standard_project_setup(REQUIRES 6.9)

set(SMART_HOME_ROOT ${CMAKE_CURRENT_SOURCE_DIR})

# Domain layer: polymorphic devices, rooms, home, scenes, logging and storage.
set(SMART_HOME_CORE_SOURCES
	${SMART_HOME_ROOT}/core/devices/base/Device.h
	${SMART_HOME_ROOT}/core/devices/base/Device.cpp
	${SMART_HOME_ROOT}/core/devices/lighting/Light.h
	${SMART_HOME_ROOT}/core/devices/lighting/Light.cpp
	${SMART_HOME_ROOT}/core/devices/climate/AirConditioner.h
	${SMART_HOME_ROOT}/core/devices/climate/AirConditioner.cpp
	${SMART_HOME_ROOT}/core/devices/climate/CeilingFan.h
	${SMART_HOME_ROOT}/core/devices/climate/CeilingFan.cpp
	${SMART_HOME_ROOT}/core/devices/climate/AirPurifier.h
	${SMART_HOME_ROOT}/core/devices/climate/AirPurifier.cpp
	${SMART_HOME_ROOT}/core/devices/media/SmartTV.h
	${SMART_HOME_ROOT}/core/devices/media/SmartTV.cpp
	${SMART_HOME_ROOT}/core/devices/curtains/Curtain.h
	${SMART_HOME_ROOT}/core/devices/curtains/Curtain.cpp
	${SMART_HOME_ROOT}/core/devices/security/DoorLock.h
	${SMART_HOME_ROOT}/core/devices/security/DoorLock.cpp
	${SMART_HOME_ROOT}/core/devices/sensors/Sensor.h
	${SMART_HOME_ROOT}/core/devices/sensors/Sensor.cpp
	${SMART_HOME_ROOT}/core/devices/DeviceFactory.h
	${SMART_HOME_ROOT}/core/devices/DeviceFactory.cpp
	${SMART_HOME_ROOT}/core/rooms/Room.h
	${SMART_HOME_ROOT}/core/rooms/Room.cpp
	${SMART_HOME_ROOT}/core/home/Home.h
	${SMART_HOME_ROOT}/core/home/Home.cpp
	${SMART_HOME_ROOT}/core/scenes/Scene.h
	${SMART_HOME_ROOT}/core/scenes/Scene.cpp
	${SMART_HOME_ROOT}/core/logging/LogBook.h
	${SMART_HOME_ROOT}/core/logging/LogBook.cpp
	${SMART_HOME_ROOT}/core/layout/LayoutTypes.h
	${SMART_HOME_ROOT}/core/layout/LayoutItem.h
	${SMART_HOME_ROOT}/core/layout/LayoutItem.cpp
	${SMART_HOME_ROOT}/core/layout/WallItem.h
	${SMART_HOME_ROOT}/core/layout/WallItem.cpp
	${SMART_HOME_ROOT}/core/layout/OpeningItem.h
	${SMART_HOME_ROOT}/core/layout/OpeningItem.cpp
	${SMART_HOME_ROOT}/core/layout/RoomItem.h
	${SMART_HOME_ROOT}/core/layout/RoomItem.cpp
	${SMART_HOME_ROOT}/core/layout/DevicePlacementItem.h
	${SMART_HOME_ROOT}/core/layout/DevicePlacementItem.cpp
	${SMART_HOME_ROOT}/core/layout/LayoutItemFactory.h
	${SMART_HOME_ROOT}/core/layout/LayoutItemFactory.cpp
	${SMART_HOME_ROOT}/core/layout/HouseDocument.h
	${SMART_HOME_ROOT}/core/layout/HouseDocument.cpp
	${SMART_HOME_ROOT}/core/layout/LayoutValidator.h
	${SMART_HOME_ROOT}/core/layout/LayoutValidator.cpp
	${SMART_HOME_ROOT}/core/layout/commands/LayoutCommand.h
	${SMART_HOME_ROOT}/core/layout/commands/LayoutCommand.cpp
	${SMART_HOME_ROOT}/core/layout/commands/CommandHistory.h
	${SMART_HOME_ROOT}/core/layout/commands/CommandHistory.cpp
	${SMART_HOME_ROOT}/infrastructure/persistence/ConfigStorage.h
	${SMART_HOME_ROOT}/infrastructure/persistence/ConfigStorage.cpp
	${SMART_HOME_ROOT}/infrastructure/persistence/HouseStorage.h
	${SMART_HOME_ROOT}/infrastructure/persistence/HouseStorage.cpp
	${SMART_HOME_ROOT}/controllers/SmartHomeController.h
	${SMART_HOME_ROOT}/controllers/SmartHomeController.cpp
	${SMART_HOME_ROOT}/controllers/HouseLibraryController.h
	${SMART_HOME_ROOT}/controllers/HouseLibraryController.cpp
	${SMART_HOME_ROOT}/controllers/HouseEditorController.h
	${SMART_HOME_ROOT}/controllers/HouseEditorController.cpp)

qt_add_library(smarthome_core STATIC ${SMART_HOME_CORE_SOURCES})
target_include_directories(smarthome_core PUBLIC ${SMART_HOME_ROOT})
target_link_libraries(smarthome_core PUBLIC Qt6::Core)
if(MSVC)
	target_compile_options(smarthome_core PUBLIC /utf-8)
endif()

set(SMART_HOME_QML_ROOT ${CMAKE_CURRENT_SOURCE_DIR}/qml)

# Shared QML types and source aliases. Both the desktop and Android targets
# compile the same files into a module with URI SmartHomeHouse.
set_source_files_properties(
	${SMART_HOME_QML_ROOT}/house.js PROPERTIES QT_RESOURCE_ALIAS house.js)

set(SMART_HOME_THEME_DIR ${SMART_HOME_QML_ROOT}/theme)
set_source_files_properties(
	${SMART_HOME_THEME_DIR}/Theme.qml PROPERTIES
		QT_RESOURCE_ALIAS "theme/Theme.qml"
		QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(
	${SMART_HOME_THEME_DIR}/Icons.qml PROPERTIES
		QT_RESOURCE_ALIAS "theme/Icons.qml"
		QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(
	${SMART_HOME_THEME_DIR}/SvgIcon.qml PROPERTIES
		QT_RESOURCE_ALIAS "theme/SvgIcon.qml")
set_source_files_properties(
	${SMART_HOME_THEME_DIR}/GlassSurface.qml PROPERTIES
		QT_RESOURCE_ALIAS "theme/GlassSurface.qml")
set(SMART_HOME_THEME_QML_SOURCES
	${SMART_HOME_THEME_DIR}/Theme.qml
	${SMART_HOME_THEME_DIR}/Icons.qml
	${SMART_HOME_THEME_DIR}/SvgIcon.qml
	${SMART_HOME_THEME_DIR}/GlassSurface.qml)

set(SMART_HOME_COMMON_DIR ${SMART_HOME_QML_ROOT}/components/common)
set(SMART_HOME_COMMON_QML_FILES
	CockpitButton.qml
	CockpitSwitch.qml
	CockpitField.qml
	CockpitCombo.qml
	CockpitSlider.qml)
set(SMART_HOME_COMMON_QML_SOURCES)
foreach(qml_file IN LISTS SMART_HOME_COMMON_QML_FILES)
	set(qml_path ${SMART_HOME_COMMON_DIR}/${qml_file})
	set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/common/${qml_file}")
	list(APPEND SMART_HOME_COMMON_QML_SOURCES ${qml_path})
endforeach()

set(SMART_HOME_DEVICES_DIR ${SMART_HOME_QML_ROOT}/components/devices)
set(SMART_HOME_DEVICES_QML_FILES
	DeviceCardBase.qml
	DeviceCardFactory.qml
	LightCard.qml
	AcCard.qml
	CurtainCard.qml
	SensorCard.qml
	DoorLockCard.qml
	CeilingFanCard.qml
	SmartTvCard.qml
	AirPurifierCard.qml)
set(SMART_HOME_DEVICES_QML_SOURCES)
foreach(qml_file IN LISTS SMART_HOME_DEVICES_QML_FILES)
	set(qml_path ${SMART_HOME_DEVICES_DIR}/${qml_file})
	set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/devices/${qml_file}")
	list(APPEND SMART_HOME_DEVICES_QML_SOURCES ${qml_path})
endforeach()

# Audio and sky services are shared by both front ends. The desktop window
# code and splash controller are intentionally absent from the Android target.
set(SMART_HOME_AUDIO_SOURCES
	${CMAKE_CURRENT_SOURCE_DIR}/app/audio/SoundManager.h
	${CMAKE_CURRENT_SOURCE_DIR}/app/audio/SoundManager.cpp)
set(SMART_HOME_SKY_SOURCES
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/SkyEffectItem.h
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/SkyEffectItem.cpp
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/MeteorShowerItem.h
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/MeteorShowerItem.cpp
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/SnowfallItem.h
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/SnowfallItem.cpp
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/SkySettings.h
	${CMAKE_CURRENT_SOURCE_DIR}/app/sky/SkySettings.cpp)

# Resource locations and aliases shared by both applications.
set(SMART_HOME_ICON_DIR ${SMART_HOME_ROOT}/resources/icons)
set(SMART_HOME_FONT_DIR ${SMART_HOME_ROOT}/resources/fonts)
set(SMART_HOME_FONT_FILES
	${SMART_HOME_FONT_DIR}/GoogleSansFlex.ttf
	${SMART_HOME_FONT_DIR}/NotoSansSC-Regular.otf
	${SMART_HOME_FONT_DIR}/NotoSansSC-Medium.otf
	${SMART_HOME_FONT_DIR}/NotoSansSC-Bold.otf
	${SMART_HOME_FONT_DIR}/GoogleSansFlex-OFL.txt
	${SMART_HOME_FONT_DIR}/NotoSansSC-OFL.txt)
set(SMART_HOME_MATERIAL_ICON_DIR ${SMART_HOME_ICON_DIR}/material)
file(GLOB SMART_HOME_MATERIAL_ICON_FILES CONFIGURE_DEPENDS ${SMART_HOME_MATERIAL_ICON_DIR}/*.svg)
set(SMART_HOME_SOUND_DIR ${SMART_HOME_ROOT}/resources/sounds)
file(GLOB_RECURSE SMART_HOME_SOUND_FILES CONFIGURE_DEPENDS ${SMART_HOME_SOUND_DIR}/*.wav)

if(ANDROID)
	include(${CMAKE_CURRENT_SOURCE_DIR}/mobile/mobile.cmake)
else()
	qt_add_executable(SmartHomeHouse
		${CMAKE_CURRENT_SOURCE_DIR}/app/main.cpp
		${CMAKE_CURRENT_SOURCE_DIR}/app/AppBootstrap.cpp
		${CMAKE_CURRENT_SOURCE_DIR}/app/AppBootstrap.h
		${CMAKE_CURRENT_SOURCE_DIR}/app/StartupFlow.cpp
		${CMAKE_CURRENT_SOURCE_DIR}/app/StartupFlow.h
		${CMAKE_CURRENT_SOURCE_DIR}/app/SystemMotion.h
		${CMAKE_CURRENT_SOURCE_DIR}/app/UiFonts.cpp
		${CMAKE_CURRENT_SOURCE_DIR}/app/UiFonts.h)
	set_source_files_properties(
		${CMAKE_CURRENT_SOURCE_DIR}/qml/Main.qml PROPERTIES QT_RESOURCE_ALIAS Main.qml)
	set_source_files_properties(
		${CMAKE_CURRENT_SOURCE_DIR}/qml/Splash.qml PROPERTIES QT_RESOURCE_ALIAS Splash.qml)

	set(SMART_HOME_PANEL_DIR ${SMART_HOME_QML_ROOT}/components/controlpanel)
	set(SMART_HOME_PANEL_QML_FILES
		ControlPanel.qml
		DevicePage.qml
		RoomPage.qml
		ScenePage.qml
		LogPage.qml
		StoragePage.qml
		SettingsPage.qml)
	set(SMART_HOME_PANEL_QML_SOURCES)
	foreach(qml_file IN LISTS SMART_HOME_PANEL_QML_FILES)
		set(qml_path ${SMART_HOME_PANEL_DIR}/${qml_file})
		set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/controlpanel/${qml_file}")
		list(APPEND SMART_HOME_PANEL_QML_SOURCES ${qml_path})
	endforeach()

	set(SMART_HOME_HOUSE_DIR ${SMART_HOME_QML_ROOT}/components/house)
	set(SMART_HOME_HOUSE_QML_FILES
		MyHousesDialog.qml)
	set(SMART_HOME_HOUSE_QML_SOURCES)
	foreach(qml_file IN LISTS SMART_HOME_HOUSE_QML_FILES)
		set(qml_path ${SMART_HOME_HOUSE_DIR}/${qml_file})
		set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/house/${qml_file}")
		list(APPEND SMART_HOME_HOUSE_QML_SOURCES ${qml_path})
	endforeach()

	set(SMART_HOME_EDITOR_DIR ${SMART_HOME_QML_ROOT}/components/editor)
	set(SMART_HOME_EDITOR_QML_FILES
		HouseEditorOverlay.qml
		EditorPalette.qml
		EditorCanvas2D.qml
		EditorInspector.qml)
	set(SMART_HOME_EDITOR_QML_SOURCES)
	foreach(qml_file IN LISTS SMART_HOME_EDITOR_QML_FILES)
		set(qml_path ${SMART_HOME_EDITOR_DIR}/${qml_file})
		set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/editor/${qml_file}")
		list(APPEND SMART_HOME_EDITOR_QML_SOURCES ${qml_path})
	endforeach()

	set(SMART_HOME_CUSTOM3D_DIR ${SMART_HOME_QML_ROOT}/components/customhouse)
	set(SMART_HOME_CUSTOM3D_QML_FILES
		CustomHouseScene3D.qml
		CustomHousePlan2D.qml
		deviceSymbols.js)
	set(SMART_HOME_CUSTOM3D_QML_SOURCES)
	foreach(qml_file IN LISTS SMART_HOME_CUSTOM3D_QML_FILES)
		set(qml_path ${SMART_HOME_CUSTOM3D_DIR}/${qml_file})
		set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/customhouse/${qml_file}")
		list(APPEND SMART_HOME_CUSTOM3D_QML_SOURCES ${qml_path})
	endforeach()

	set(SMART_HOME_WINDOW_DIR ${SMART_HOME_QML_ROOT}/components/window)
	set(SMART_HOME_WINDOW_QML_FILES
		WindowButton.qml
		WindowControls.qml
		WindowDragArea.qml
		WindowChrome.qml)
	set(SMART_HOME_WINDOW_QML_SOURCES)
	foreach(qml_file IN LISTS SMART_HOME_WINDOW_QML_FILES)
		set(qml_path ${SMART_HOME_WINDOW_DIR}/${qml_file})
		set_source_files_properties(${qml_path} PROPERTIES QT_RESOURCE_ALIAS "components/window/${qml_file}")
		list(APPEND SMART_HOME_WINDOW_QML_SOURCES ${qml_path})
	endforeach()

	qt_add_qml_module(SmartHomeHouse URI SmartHomeHouse VERSION 1.0
		SOURCES
			${SMART_HOME_AUDIO_SOURCES}
			${SMART_HOME_SKY_SOURCES}
		QML_FILES
			${CMAKE_CURRENT_SOURCE_DIR}/qml/Main.qml
			${CMAKE_CURRENT_SOURCE_DIR}/qml/Splash.qml
			${CMAKE_CURRENT_SOURCE_DIR}/qml/house.js
			${SMART_HOME_THEME_QML_SOURCES}
			${SMART_HOME_COMMON_QML_SOURCES}
			${SMART_HOME_DEVICES_QML_SOURCES}
			${SMART_HOME_PANEL_QML_SOURCES}
			${SMART_HOME_HOUSE_QML_SOURCES}
			${SMART_HOME_EDITOR_QML_SOURCES}
			${SMART_HOME_CUSTOM3D_QML_SOURCES}
			${SMART_HOME_WINDOW_QML_SOURCES})
	target_include_directories(SmartHomeHouse PRIVATE
		${CMAKE_CURRENT_SOURCE_DIR}/app/audio
		${CMAKE_CURRENT_SOURCE_DIR}/app/sky)
	target_link_libraries(SmartHomeHouse PRIVATE smarthome_core Qt6::Quick Qt6::Quick3D Qt6::QuickControls2 Qt6::Multimedia)

	# Application icon (window, taskbar and Explorer), Windows version metadata
	# and the semantic version shown to QML/C++.
	qt_add_resources(SmartHomeHouse "smarthome_icons"
		PREFIX "/icons"
		BASE ${SMART_HOME_ICON_DIR}
		FILES ${SMART_HOME_ICON_DIR}/app.ico)
	qt_add_resources(SmartHomeHouse "smarthome_fonts"
		PREFIX "/fonts"
		BASE ${SMART_HOME_FONT_DIR}
		FILES ${SMART_HOME_FONT_FILES})
	qt_add_resources(SmartHomeHouse "smarthome_material_icons"
		PREFIX "/icons/material"
		BASE ${SMART_HOME_MATERIAL_ICON_DIR}
		FILES ${SMART_HOME_MATERIAL_ICON_FILES})
	qt_add_resources(SmartHomeHouse "smarthome_sounds"
		PREFIX "/sounds"
		BASE ${SMART_HOME_SOUND_DIR}
		FILES ${SMART_HOME_SOUND_FILES})
	if(WIN32)
		target_sources(SmartHomeHouse PRIVATE ${SMART_HOME_ROOT}/resources/windows/SmartHomeHouse.rc)
	endif()
	target_compile_definitions(SmartHomeHouse PRIVATE SMART_HOME_VERSION="${PROJECT_VERSION}")

	option(SMART_HOME_BUILD_TESTS "Build SmartHomeHouse controller tests" OFF)
	if(SMART_HOME_BUILD_TESTS)
		find_package(Qt6 6.5 REQUIRED COMPONENTS Test)
		enable_testing()
		qt_add_executable(tst_smarthome ${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_smarthome.cpp)
		target_link_libraries(tst_smarthome PRIVATE smarthome_core Qt6::Test)
		add_test(NAME tst_smarthome COMMAND tst_smarthome)

		qt_add_executable(tst_layout ${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_layout.cpp)
		target_link_libraries(tst_layout PRIVATE smarthome_core Qt6::Test)
		add_test(NAME tst_layout COMMAND tst_layout)

		qt_add_executable(tst_sky
			${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_sky.cpp
			${SMART_HOME_SKY_SOURCES})
		target_include_directories(tst_sky PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/app/sky)
		target_link_libraries(tst_sky PRIVATE Qt6::Quick Qt6::Test)
		add_test(NAME tst_sky COMMAND tst_sky)

		qt_add_executable(tst_audio
			${CMAKE_CURRENT_SOURCE_DIR}/tests/tst_audio.cpp
			${SMART_HOME_AUDIO_SOURCES})
		qt_add_resources(tst_audio "tst_audio_sounds"
			PREFIX "/sounds"
			BASE ${SMART_HOME_SOUND_DIR}
			FILES ${SMART_HOME_SOUND_FILES})
		target_include_directories(tst_audio PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/app/audio)
		target_link_libraries(tst_audio PRIVATE Qt6::Multimedia Qt6::Qml Qt6::Test)
		add_test(NAME tst_audio COMMAND tst_audio)
	endif()
endif()
