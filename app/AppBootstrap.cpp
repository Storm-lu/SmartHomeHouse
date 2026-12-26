#include "AppBootstrap.h"

#include "audio/SoundManager.h"
#include "sky/SkySettings.h"
#include "../controllers/HouseEditorController.h"
#include "../controllers/HouseLibraryController.h"
#include "../controllers/SmartHomeController.h"

#include <QGuiApplication>
#include <QIcon>
#include <QQmlContext>
#include <QQmlApplicationEngine>
#include <QVariant>

int AppBootstrap::run(int argc, char *argv[])
{
	QGuiApplication app(argc, argv);
	QCoreApplication::setOrganizationName(QStringLiteral("SmartHome"));
	QCoreApplication::setApplicationName(QStringLiteral("SmartHomeHouse"));
	QCoreApplication::setApplicationVersion(QStringLiteral(SMART_HOME_VERSION));
	app.setWindowIcon(QIcon(QStringLiteral(":/icons/app.ico")));

	// The controller owns the real Home model.  Its Q_INVOKABLE API is what the
	// drawer's device/room/scene/storage pages call.
	SmartHomeController controller;
	HouseLibraryController houseLibrary(&controller);
	HouseEditorController houseEditor(&houseLibrary);
	SkySettings skySettings;
	SoundManager soundManager;

	QQmlApplicationEngine engine;
	engine.rootContext()->setContextProperty(QStringLiteral("homeBackend"), &controller);
	engine.rootContext()->setContextProperty(QStringLiteral("houseLibrary"), &houseLibrary);
	engine.rootContext()->setContextProperty(QStringLiteral("houseEditor"), &houseEditor);
	engine.setInitialProperties({
		{ QStringLiteral("soundManager"), QVariant::fromValue(&soundManager) },
		{ QStringLiteral("skySettings"), QVariant::fromValue(&skySettings) }
	});
	engine.loadFromModule("SmartHomeHouse", "Main");
	return engine.rootObjects().isEmpty() ? -1 : app.exec();
}
