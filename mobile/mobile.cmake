# Android application target. This file is included from the root CMakeLists
# so the shared source-file aliases and QML lists keep their directory scope.

set(SMART_HOME_MOBILE_QML_DIR ${CMAKE_CURRENT_LIST_DIR}/qml)

# The Android app follows its own release version. The desktop application
# keeps using PROJECT_VERSION from the top-level CMakeLists.txt.
set(SMART_HOME_MOBILE_VERSION "1.0.0")
set(SMART_HOME_ANDROID_VERSION_CODE 10000)

set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/MobileMain.qml PROPERTIES
		QT_RESOURCE_ALIAS "MobileMain.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/scene/HouseScene3D.qml PROPERTIES
		QT_RESOURCE_ALIAS "scene/HouseScene3D.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/scene/HousePlan2D.qml PROPERTIES
		QT_RESOURCE_ALIAS "scene/HousePlan2D.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/BottomNavBar.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/BottomNavBar.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/BottomSheet.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/BottomSheet.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/RoomChipRow.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/RoomChipRow.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/ViewToolbar.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/ViewToolbar.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/ToastBanner.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/ToastBanner.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/QuickActionsBar.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/QuickActionsBar.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/KeyboardScrollView.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/KeyboardScrollView.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/components/StartupSplash.qml PROPERTIES
		QT_RESOURCE_ALIAS "components/StartupSplash.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/pages/DevicePage.qml PROPERTIES
		QT_RESOURCE_ALIAS "pages/DevicePage.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/pages/ScenePage.qml PROPERTIES
		QT_RESOURCE_ALIAS "pages/ScenePage.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/pages/LogPage.qml PROPERTIES
		QT_RESOURCE_ALIAS "pages/LogPage.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/pages/SettingsPage.qml PROPERTIES
		QT_RESOURCE_ALIAS "pages/SettingsPage.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/pages/RoomPage.qml PROPERTIES
		QT_RESOURCE_ALIAS "pages/RoomPage.qml")
set_source_files_properties(
	${SMART_HOME_MOBILE_QML_DIR}/pages/StoragePage.qml PROPERTIES
		QT_RESOURCE_ALIAS "pages/StoragePage.qml")

qt_add_executable(SmartHomeMobile
	${CMAKE_CURRENT_LIST_DIR}/main.cpp
	${CMAKE_CURRENT_LIST_DIR}/startup/MobileStartupFlow.cpp
	${CMAKE_CURRENT_LIST_DIR}/startup/MobileStartupFlow.h
	${CMAKE_CURRENT_LIST_DIR}/storage/MobileStorage.cpp
	${CMAKE_CURRENT_LIST_DIR}/storage/MobileStorage.h
	${SMART_HOME_ROOT}/app/UiFonts.cpp
	${SMART_HOME_ROOT}/app/UiFonts.h)

qt_add_qml_module(SmartHomeMobile URI SmartHomeHouse VERSION 1.0
	SOURCES
		${SMART_HOME_AUDIO_SOURCES}
		${SMART_HOME_SKY_SOURCES}
	QML_FILES
		${SMART_HOME_MOBILE_QML_DIR}/MobileMain.qml
		${SMART_HOME_MOBILE_QML_DIR}/scene/HouseScene3D.qml
		${SMART_HOME_MOBILE_QML_DIR}/scene/HousePlan2D.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/BottomNavBar.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/BottomSheet.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/RoomChipRow.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/ViewToolbar.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/ToastBanner.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/QuickActionsBar.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/KeyboardScrollView.qml
		${SMART_HOME_MOBILE_QML_DIR}/components/StartupSplash.qml
		${SMART_HOME_MOBILE_QML_DIR}/pages/DevicePage.qml
		${SMART_HOME_MOBILE_QML_DIR}/pages/ScenePage.qml
		${SMART_HOME_MOBILE_QML_DIR}/pages/LogPage.qml
		${SMART_HOME_MOBILE_QML_DIR}/pages/SettingsPage.qml
		${SMART_HOME_MOBILE_QML_DIR}/pages/RoomPage.qml
		${SMART_HOME_MOBILE_QML_DIR}/pages/StoragePage.qml
		${SMART_HOME_QML_ROOT}/house.js
		${SMART_HOME_THEME_QML_SOURCES}
		${SMART_HOME_COMMON_QML_SOURCES}
		${SMART_HOME_DEVICES_QML_SOURCES})

target_include_directories(SmartHomeMobile PRIVATE
	${SMART_HOME_ROOT}/app/audio
	${SMART_HOME_ROOT}/app/sky)
target_link_libraries(SmartHomeMobile PRIVATE
	smarthome_core
	Qt6::Quick
	Qt6::Quick3D
	Qt6::QuickControls2
	Qt6::Multimedia)
target_compile_definitions(SmartHomeMobile PRIVATE
	SMART_HOME_VERSION="${SMART_HOME_MOBILE_VERSION}")

# Keep the same runtime resource paths as the desktop target.
qt_add_resources(SmartHomeMobile "smarthome_icons"
	PREFIX "/icons"
	BASE ${SMART_HOME_ICON_DIR}
	FILES ${SMART_HOME_ICON_DIR}/app.ico)
qt_add_resources(SmartHomeMobile "smarthome_fonts"
	PREFIX "/fonts"
	BASE ${SMART_HOME_FONT_DIR}
	FILES ${SMART_HOME_FONT_FILES})
qt_add_resources(SmartHomeMobile "smarthome_material_icons"
	PREFIX "/icons/material"
	BASE ${SMART_HOME_MATERIAL_ICON_DIR}
	FILES ${SMART_HOME_MATERIAL_ICON_FILES})
qt_add_resources(SmartHomeMobile "smarthome_sounds"
	PREFIX "/sounds"
	BASE ${SMART_HOME_SOUND_DIR}
	FILES ${SMART_HOME_SOUND_FILES})

set_target_properties(SmartHomeMobile PROPERTIES
	QT_ANDROID_PACKAGE_NAME "com.stormlu.smarthomehouse"
	QT_ANDROID_APP_NAME "SmartHomeHouse"
	QT_ANDROID_VERSION_NAME "${SMART_HOME_MOBILE_VERSION}"
	QT_ANDROID_VERSION_CODE "${SMART_HOME_ANDROID_VERSION_CODE}"
	QT_ANDROID_COMPILE_SDK_VERSION "36"
	QT_ANDROID_TARGET_SDK_VERSION "36"
	QT_ANDROID_PACKAGE_SOURCE_DIR "${SMART_HOME_ROOT}/mobile/android")
