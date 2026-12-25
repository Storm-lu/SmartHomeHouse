#include "AppBootstrap.h"

#include "audio/SoundManager.h"
#include "../controllers/SmartHomeController.h"

#include <QGuiApplication>
#include <QQmlContext>
#include <QQmlApplicationEngine>
#include <QVariant>

int AppBootstrap::run(int argc, char *argv[])
{
	QGuiApplication app(argc, argv);
	QCoreApplication::setOrganizationName(QStringLiteral("SmartHome"));
	QCoreApplication::setApplicationName(QStringLiteral("SmartHomeHouse"));

	// The controller owns the real Home model.  Its Q_INVOKABLE API is what the
	// drawer's device/room/scene/storage pages call.
	SmartHomeController controller;
	SoundManager soundManager;

	QQmlApplicationEngine engine;
	engine.rootContext()->setContextProperty(QStringLiteral("homeBackend"), &controller);
	engine.setInitialProperties({
		{ QStringLiteral("soundManager"), QVariant::fromValue(&soundManager) }
	});
	engine.loadFromModule("SmartHomeHouse", "Main");
	return engine.rootObjects().isEmpty() ? -1 : app.exec();
}
