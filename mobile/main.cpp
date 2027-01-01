#include "app/UiFonts.h"
#include "app/audio/SoundManager.h"
#include "app/sky/SkySettings.h"
#include "controllers/SmartHomeController.h"
#include "storage/MobileStorage.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

int main(int argc, char *argv[])
{
#ifdef Q_OS_ANDROID
	// Android's libhwui can abort while Qt tears down on Activity exit.
	// Let Android reap the process instead of calling exit(); see
	// https://doc.qt.io/qt-6.11/android-environment-variables.html
	qputenv("QT_ANDROID_NO_EXIT_CALL", "1");
#endif
	QGuiApplication app(argc, argv);

	// Set the identity before constructing services: QSettings-backed
	// preferences and the log book resolve their paths from these names.
	QCoreApplication::setOrganizationName(QStringLiteral("SmartHome"));
	QCoreApplication::setApplicationName(QStringLiteral("SmartHomeHouse"));
	QCoreApplication::setApplicationVersion(QStringLiteral(SMART_HOME_VERSION));

	UiFonts::install();

	SmartHomeController controller;
	SoundManager soundManager;
	SkySettings skySettings;
	MobileStorage mobileStorage;

	QQmlApplicationEngine engine;
	// The same context names as the desktop StartupFlow keep the shared QML
	// components working without a mobile-specific abstraction layer.
	engine.rootContext()->setContextProperty(QStringLiteral("homeBackend"), &controller);
	engine.rootContext()->setContextProperty(QStringLiteral("soundManager"), &soundManager);
	engine.rootContext()->setContextProperty(QStringLiteral("skySettings"), &skySettings);
	engine.rootContext()->setContextProperty(QStringLiteral("mobileStorage"), &mobileStorage);
	engine.loadFromModule(QStringLiteral("SmartHomeHouse"), QStringLiteral("MobileMain"));

	if (engine.rootObjects().isEmpty())
		return -1;
	return app.exec();
}
