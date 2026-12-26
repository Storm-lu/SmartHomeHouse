#include "StartupFlow.h"

#include "audio/SoundManager.h"
#include "sky/SkySettings.h"
#include "../controllers/HouseEditorController.h"
#include "../controllers/HouseLibraryController.h"
#include "../controllers/SmartHomeController.h"

#include <QAbstractAnimation>
#include <QCoreApplication>
#include <QEasingCurve>
#include <QGuiApplication>
#include <QParallelAnimationGroup>
#include <QPropertyAnimation>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QScreen>
#include <QTimer>
#include <QVariant>

#ifdef Q_OS_WIN
#  ifndef NOMINMAX
#    define NOMINMAX
#  endif
#  include <windows.h>
#endif

namespace {
constexpr int kMinimumVisibleMs = 2600;
constexpr int kFadeDurationMs = 320;
} // namespace

StartupFlow::StartupFlow(QObject* parent)
	: QObject(parent)
	, m_engine(std::make_unique<QQmlApplicationEngine>())
{
	m_stageTimer = new QTimer(this);
	m_stageTimer->setSingleShot(true);
	connect(m_stageTimer, &QTimer::timeout, this, &StartupFlow::advanceStage);

	m_handoverTimer = new QTimer(this);
	m_handoverTimer->setSingleShot(true);
	connect(m_handoverTimer, &QTimer::timeout, this, &StartupFlow::maybeBeginHandover);

	// The separate splash window is loaded first.  Main.qml (and every service
	// whose construction it needs) is only created at the "构建三维场景" beat.
	m_engine->rootContext()->setContextProperty(QStringLiteral("startupState"), this);
	connect(m_engine.get(), &QQmlApplicationEngine::objectCreationFailed, this,
		[this](const QUrl& url) {
			fail(QStringLiteral("无法加载界面：%1").arg(url.toString()));
		});
}

StartupFlow::~StartupFlow() = default;

QString StartupFlow::version() const
{
	return QCoreApplication::applicationVersion();
}

QString StartupFlow::qtVersion() const
{
	return QString::fromLatin1(qVersion());
}

bool StartupFlow::start()
{
	if (m_running || m_splashWindow)
		return false;

	m_engine->loadFromModule("SmartHomeHouse", "Splash");
	if (m_engine->rootObjects().isEmpty())
		return false;
	m_splashWindow = qobject_cast<QWindow*>(m_engine->rootObjects().constFirst());
	if (!m_splashWindow) {
		fail(QStringLiteral("Splash 不是窗口根对象"));
		return false;
	}

	centerOnPrimaryScreen(m_splashWindow);
	m_splashWindow->setOpacity(1.0);
	m_splashWindow->show();
	m_splashWindow->raise();
	m_splashWindow->requestActivate();

	beginSequence();
	return true;
}

void StartupFlow::beginSequence()
{
	m_stageTimer->stop();
	m_handoverTimer->stop();

	m_nextStage = 0;
	m_running = true;
	m_ready = false;
	m_frameSeen = false;
	m_expectingMainFrame = false;
	m_handoverStarted = false;
	m_skipRequested = false;

	m_shownAt.start();
	emit splashShown();
	advanceStage();
}

void StartupFlow::advanceStage()
{
	if (!m_running || m_handoverStarted)
		return;

	switch (m_nextStage) {
	case 0:
		setStatus(QStringLiteral("正在读取配置…"), 0.06);
		ensureSettings();
		break;
	case 1:
		setStatus(QStringLiteral("正在注册设备类型…"), 0.24);
		ensureController();
		break;
	case 2:
		setStatus(QStringLiteral("正在载入户型…"), 0.42);
		ensureHouses();
		break;
	case 3:
		setStatus(QStringLiteral("正在初始化音频…"), 0.60);
		ensureAudio();
		break;
	case 4:
		setStatus(QStringLiteral("正在构建三维场景…"), 0.78);
		loadMainWindow();
		break;
	default:
		return;
	}

	++m_nextStage;
	if (m_running && m_nextStage < 5)
		scheduleNextStage();
}

void StartupFlow::scheduleNextStage()
{
	if (!m_running)
		return;
	// Yield to the event loop between stages so the splash can paint each real
	// state, but never hold a stage back with an artificial timer.
	m_stageTimer->start(0);
}

void StartupFlow::ensureSettings()
{
	if (!m_settings)
		m_settings = std::make_unique<SkySettings>();
}

void StartupFlow::ensureController()
{
	if (!m_controller)
		m_controller = std::make_unique<SmartHomeController>();
}

void StartupFlow::ensureHouses()
{
	if (!m_controller)
		return;
	if (!m_houseLibrary)
		m_houseLibrary = std::make_unique<HouseLibraryController>(m_controller.get());
	if (!m_houseEditor)
		m_houseEditor = std::make_unique<HouseEditorController>(m_houseLibrary.get());
}

void StartupFlow::ensureAudio()
{
	if (!m_soundManager) {
		m_soundManager = std::make_unique<SoundManager>();
		m_soundManager->playStartupOnce();
	}
}

void StartupFlow::loadMainWindow()
{
	if (!m_controller || !m_houseLibrary || !m_houseEditor || !m_settings || !m_soundManager) {
		fail(QStringLiteral("启动服务未按顺序完成初始化"));
		return;
	}

	if (!m_mainWindow) {
		m_engine->rootContext()->setContextProperty(QStringLiteral("homeBackend"), m_controller.get());
		m_engine->rootContext()->setContextProperty(QStringLiteral("houseLibrary"), m_houseLibrary.get());
		m_engine->rootContext()->setContextProperty(QStringLiteral("houseEditor"), m_houseEditor.get());
		m_engine->setInitialProperties({
			{ QStringLiteral("soundManager"), QVariant::fromValue(m_soundManager.get()) },
			{ QStringLiteral("skySettings"), QVariant::fromValue(m_settings.get()) }
		});

		m_engine->loadFromModule("SmartHomeHouse", "Main");
		// The engine keeps the splash window in its root-object list. Pick the
		// newly created top-level window rather than the first (splash) root.
		for (QObject* rootObject : m_engine->rootObjects()) {
			auto* window = qobject_cast<QQuickWindow*>(rootObject);
			if (window && window != m_splashWindow) {
				m_mainWindow = window;
				break;
			}
		}
		if (!m_mainWindow) {
			fail(QStringLiteral("主窗口加载失败"));
			return;
		}

		// The native main window is shown at opacity 0 first. This gives QtQuick
		// a real first frame to composite while the splash still owns the screen.
		m_mainWindow->setOpacity(0.0);
		m_expectingMainFrame = false;
		connect(m_mainWindow, &QQuickWindow::frameSwapped, this, &StartupFlow::onMainFrameSwapped);
		connect(m_mainWindow, &QWindow::visibleChanged, this, [this](bool visible) {
			// QtQuick applies the main window's visible state asynchronously on
			// some platforms. Activate it as soon as it is really on screen.
			if (visible && !m_running)
				activateMainWindow();
		});
		connect(m_mainWindow, &QWindow::activeChanged, this, [this]() {
			// Showing Main at zero opacity is enough to give it a first rendered
			// frame, but on Windows it can also steal activation from the splash.
			// Keep keyboard focus on the splash until the handover actually starts.
			if (m_running && !m_handoverStarted && m_mainWindow && m_mainWindow->isActive()
				&& m_splashWindow && m_splashWindow->isVisible()) {
				m_splashWindow->raise();
				m_splashWindow->requestActivate();
			}
		});
	}

	m_expectingMainFrame = true;
	m_mainWindow->setOpacity(0.0);
	setMainWindowVisible(true);
}

void StartupFlow::onMainFrameSwapped()
{
	if (!m_running || !m_expectingMainFrame)
		return;
	m_expectingMainFrame = false;
	if (!m_ready) {
		m_frameSeen = true;
		m_ready = true;
		setStatus(QStringLiteral("就绪"), 1.0);
	}
	maybeBeginHandover();
}

void StartupFlow::maybeBeginHandover()
{
	if (!m_running || m_handoverStarted || !m_ready || !m_frameSeen)
		return;

	if (!m_skipRequested) {
		const qint64 remaining = kMinimumVisibleMs - m_shownAt.elapsed();
		if (remaining > 0) {
			if (!m_handoverTimer->isActive())
				m_handoverTimer->start(static_cast<int>(remaining));
			return;
		}
	}

	if (m_handoverTimer->isActive())
		m_handoverTimer->stop();
	startHandover();
}

void StartupFlow::startHandover()
{
	if (m_handoverStarted || !m_splashWindow || !m_mainWindow)
		return;
	m_handoverStarted = true;

	auto* group = new QParallelAnimationGroup(this);
	auto* fadeOut = new QPropertyAnimation(m_splashWindow, "opacity", group);
	fadeOut->setDuration(kFadeDurationMs);
	fadeOut->setStartValue(m_splashWindow->opacity());
	fadeOut->setEndValue(0.0);
	fadeOut->setEasingCurve(QEasingCurve::InOutCubic);

	auto* fadeIn = new QPropertyAnimation(m_mainWindow, "opacity", group);
	fadeIn->setDuration(kFadeDurationMs);
	fadeIn->setStartValue(m_mainWindow->opacity());
	fadeIn->setEndValue(1.0);
	fadeIn->setEasingCurve(QEasingCurve::OutCubic);

	m_handoverAnimation = group;
	connect(group, &QParallelAnimationGroup::finished, this, [this, group]() {
		if (m_handoverAnimation == group)
			m_handoverAnimation = nullptr;
		group->deleteLater();
		finishHandover();
	});
	group->start();

	// QPropertyAnimation can update a native window's opacity without delivering
	// its finished callback on every platform/compositor combination. Keep the
	// handover deterministic: when the fade budget has elapsed, complete it.
	QTimer::singleShot(kFadeDurationMs + 60, this, [this]() {
		if (m_running && m_handoverStarted)
			finishHandover();
	});
}

void StartupFlow::finishHandover()
{
	if (m_handoverAnimation) {
		QAbstractAnimation* animation = m_handoverAnimation;
		m_handoverAnimation = nullptr;
		animation->stop();
		animation->deleteLater();
	}
	m_running = false;
	m_handoverStarted = false;
	m_expectingMainFrame = false;

	if (m_splashWindow) {
		m_splashWindow->setVisible(false);
	}
	if (m_mainWindow) {
		m_mainWindow->setOpacity(1.0);
		m_mainWindow->show();
		m_mainWindow->raise();
		m_mainWindow->requestActivate();
	}
	// Re-hide after the main window has become active. This guards against a
	// Windows activation quirk where the previous top-level window briefly
	// remains (or becomes) visible after show()/requestActivate().
	QTimer::singleShot(0, this, [this]() {
		if (m_splashWindow && m_splashWindow->isVisible())
			m_splashWindow->setVisible(false);
		// The splash can briefly be re-raised by Windows while the main window
		// is being activated. Give the foreground back to the main window after
		// that final hide, otherwise focus stays on a hidden splash window.
		QTimer::singleShot(80, this, [this]() {
			if (!m_running)
				activateMainWindow();
		});
	});

	emit handoverFinished();
}

void StartupFlow::activateMainWindow()
{
	if (!m_mainWindow)
		return;
	m_mainWindow->raise();
	m_mainWindow->requestActivate();
#ifdef Q_OS_WIN
	// QWindow::requestActivate() goes through the platform theme and is not
	// always honoured immediately after the previous top-level was hidden.
	// The process already owns the foreground, so hand it over explicitly.
	const HWND hwnd = reinterpret_cast<HWND>(m_mainWindow->winId());
	::SetForegroundWindow(hwnd);
	::SetFocus(hwnd);
#endif
}

void StartupFlow::requestSkip()
{
	if (!m_running || m_handoverStarted)
		return;
	if (m_skipRequested)
		return;
	if (m_soundManager)
		m_soundManager->play(SoundManager::SoundId::Click);

	m_skipRequested = true;
	if (m_stageTimer->isActive())
		m_stageTimer->start(0);
	maybeBeginHandover();
}

void StartupFlow::requestReplay()
{
	if (m_running || !m_splashWindow || !m_mainWindow || !m_soundManager)
		return;

	m_stageTimer->stop();
	m_handoverTimer->stop();
	m_expectingMainFrame = false;

	if (m_soundManager)
		m_soundManager->play(SoundManager::SoundId::Startup);

	m_mainWindow->setOpacity(0.0);
	setMainWindowVisible(false);
	m_mainWindow->setVisible(false);

	centerOnPrimaryScreen(m_splashWindow);
	m_splashWindow->setOpacity(1.0);
	m_splashWindow->show();
	m_splashWindow->raise();
	m_splashWindow->requestActivate();

	beginSequence();
}

void StartupFlow::setStatus(const QString& status, qreal progress)
{
	m_status = status;
	m_progress = qBound<qreal>(0.0, progress, 1.0);
	emit stateChanged();
}

void StartupFlow::setMainWindowVisible(bool visible)
{
	if (m_mainWindowVisible == visible)
		return;
	m_mainWindowVisible = visible;
	emit mainWindowVisibleChanged();
}

void StartupFlow::centerOnPrimaryScreen(QWindow* window)
{
	if (!window)
		return;
	if (QScreen* screen = QGuiApplication::primaryScreen()) {
		const QRect area = screen->availableGeometry();
		window->setPosition(area.center().x() - window->width() / 2,
			area.center().y() - window->height() / 2);
	}
}

void StartupFlow::fail(const QString& reason)
{
	qCritical().noquote() << QStringLiteral("[StartupFlow]") << reason;
	m_running = false;
	m_handoverStarted = false;
	m_expectingMainFrame = false;
	m_stageTimer->stop();
	m_handoverTimer->stop();
	if (m_splashWindow)
		m_splashWindow->setVisible(false);
	if (m_mainWindow)
		m_mainWindow->setVisible(false);
	QCoreApplication::exit(-1);
}
