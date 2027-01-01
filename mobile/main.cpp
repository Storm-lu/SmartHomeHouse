#include "app/UiFonts.h"
#include "app/audio/SoundManager.h"
#include "app/sky/SkySettings.h"
#include "controllers/SmartHomeController.h"
#include "startup/MobileStartupFlow.h"
#include "storage/MobileStorage.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickWindow>

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QtCore/qcoreapplication_platform.h>
#include <QtCore/qnativeinterface.h>

namespace {
bool androidAnimationsEnabled()
{
	const QJniObject context = QNativeInterface::QAndroidApplication::context();
	if (!context.isValid())
		return true;
	const QJniObject resolver = context.callObjectMethod(
		"getContentResolver", "()Landroid/content/ContentResolver;");
	const QJniObject key = QJniObject::getStaticObjectField(
		"android/provider/Settings$Global", "ANIMATOR_DURATION_SCALE",
		"Ljava/lang/String;");
	if (!resolver.isValid() || !key.isValid())
		return true;
	const float scale = QJniObject::callStaticMethod<jfloat>(
		"android/provider/Settings$Global", "getFloat",
		"(Landroid/content/ContentResolver;Ljava/lang/String;F)F",
		resolver.object(), key.object(), 1.0f);
	return scale > 0.0f;
}
}
#endif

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
	MobileStartupFlow startupFlow(&soundManager);

	QQmlApplicationEngine engine;
	QObject::connect(&app, &QGuiApplication::applicationStateChanged, &startupFlow,
		[&startupFlow](Qt::ApplicationState state) {
			startupFlow.setApplicationActive(state == Qt::ApplicationActive);
		});
	startupFlow.setApplicationActive(
		QGuiApplication::applicationState() == Qt::ApplicationActive);
	// The same context names as the desktop StartupFlow keep the shared QML
	// components working without a mobile-specific abstraction layer.
	engine.rootContext()->setContextProperty(QStringLiteral("homeBackend"), &controller);
	engine.rootContext()->setContextProperty(QStringLiteral("soundManager"), &soundManager);
	engine.rootContext()->setContextProperty(QStringLiteral("skySettings"), &skySettings);
	engine.rootContext()->setContextProperty(QStringLiteral("mobileStorage"), &mobileStorage);
	engine.rootContext()->setContextProperty(QStringLiteral("startupState"), &startupFlow);
#ifdef Q_OS_ANDROID
	// Theme.qml reads this on every platform. Android's accessibility
	// "Remove animations" sets the animator duration scale to zero.
	engine.rootContext()->setContextProperty(
		QStringLiteral("systemAnimationsEnabled"), androidAnimationsEnabled());
#endif
	engine.loadFromModule(QStringLiteral("SmartHomeHouse"), QStringLiteral("MobileMain"));

	if (engine.rootObjects().isEmpty())
		return -1;
	QQuickWindow* window = qobject_cast<QQuickWindow*>(engine.rootObjects().constFirst());
	if (!window)
		return -1;
	QObject::connect(window, &QQuickWindow::frameSwapped, &startupFlow,
		&MobileStartupFlow::onSceneFrameReady, Qt::QueuedConnection);
	if (!startupFlow.start())
		return -1;
	return app.exec();
}
