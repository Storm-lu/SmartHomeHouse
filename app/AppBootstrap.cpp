#include "AppBootstrap.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>

int AppBootstrap::run(int argc, char *argv[])
{
	QGuiApplication app(argc, argv);
	QQmlApplicationEngine engine;
	engine.loadFromModule("SmartHomeHouse", "Main");
	return engine.rootObjects().isEmpty() ? -1 : app.exec();
}
