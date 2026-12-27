#include "AppBootstrap.h"

#include "StartupFlow.h"
#include "UiFonts.h"

#include <QGuiApplication>
#include <QIcon>

int AppBootstrap::run(int argc, char *argv[])
{
	QGuiApplication app(argc, argv);
	QCoreApplication::setOrganizationName(QStringLiteral("SmartHome"));
	QCoreApplication::setApplicationName(QStringLiteral("SmartHomeHouse"));
	QCoreApplication::setApplicationVersion(QStringLiteral(SMART_HOME_VERSION));
	app.setWindowIcon(QIcon(QStringLiteral(":/icons/app.ico")));
	UiFonts::install();

	StartupFlow startup;
	if (!startup.start())
		return -1;
	return app.exec();
}
