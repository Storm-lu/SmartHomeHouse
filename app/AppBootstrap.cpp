#include "AppBootstrap.h"

#include "StartupFlow.h"
#include "UiFonts.h"

#include <QGuiApplication>
#include <QIcon>
#include <QAbstractNativeEventFilter>
#include <QWindow>
#ifdef Q_OS_WIN
#  ifndef NOMINMAX
#    define NOMINMAX
#  endif
#  include <windows.h>

namespace {
// Qt 6.11's Windows QPA synthesizes a duplicate MouseButtonPress from
// WM_NCHITTEST for a CustomizeWindowHint + ExpandedClientAreaHint window that
// does not declare any caption-button hints (handleNonClientHitTest() falls
// into its legacy CustomizeWindowHint branch). The extra press cancels an
// active MouseArea press-and-hold gesture, such as the door-lock unlock guard.
// This window draws and handles its own chrome, so answer hit tests as client
// area instead of letting QPA synthesize caption-button pointer events.
class CustomChromeHitTestFilter final : public QAbstractNativeEventFilter
{
public:
	bool nativeEventFilter(const QByteArray& eventType, void* message, qintptr* result) override
	{
		if (eventType != "windows_generic_MSG" && eventType != "windows_dispatcher_MSG")
			return false;
		const MSG* msg = static_cast<const MSG*>(message);
		if (msg->message != WM_NCHITTEST)
			return false;

		const HWND hwnd = msg->hwnd;
		const QWindowList windows = QGuiApplication::topLevelWindows();
		for (QWindow* window : windows) {
			if (!window || !window->handle()
				|| reinterpret_cast<HWND>(window->winId()) != hwnd)
				continue;
			const Qt::WindowFlags flags = window->flags();
			constexpr Qt::WindowFlags captionHints = Qt::WindowTitleHint
				| Qt::WindowMinimizeButtonHint | Qt::WindowMaximizeButtonHint
				| Qt::WindowCloseButtonHint;
			if (flags.testFlag(Qt::CustomizeWindowHint)
				&& flags.testFlag(Qt::ExpandedClientAreaHint)
				&& !flags.testAnyFlags(captionHints)) {
				if (result)
					*result = HTCLIENT;
				return true;
			}
			break;
		}
		return false;
	}
};
} // namespace
#endif

int AppBootstrap::run(int argc, char *argv[])
{
	QGuiApplication app(argc, argv);
#ifdef Q_OS_WIN
	CustomChromeHitTestFilter hitTestFilter;
	app.installNativeEventFilter(&hitTestFilter);
#endif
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
