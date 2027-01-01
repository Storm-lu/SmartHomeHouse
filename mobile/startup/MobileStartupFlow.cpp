#include "MobileStartupFlow.h"

#include "app/audio/SoundManager.h"

#include <QCoreApplication>
#include <QTimer>
#include <QString>

MobileStartupFlow::MobileStartupFlow(SoundManager* soundManager, QObject* parent)
	: QObject(parent)
	, m_soundManager(soundManager)
{
	m_stageTimer = new QTimer(this);
	m_stageTimer->setSingleShot(true);
	connect(m_stageTimer, &QTimer::timeout, this, &MobileStartupFlow::advanceStage);

	m_minTimer = new QTimer(this);
	m_minTimer->setSingleShot(true);
	connect(m_minTimer, &QTimer::timeout, this, [this]() {
		m_minElapsed = true;
		maybeBeginHandover();
	});

	m_fadeTimer = new QTimer(this);
	m_fadeTimer->setSingleShot(true);
	connect(m_fadeTimer, &QTimer::timeout, this, &MobileStartupFlow::finishHandover);
}

QString MobileStartupFlow::version() const
{
	return QCoreApplication::applicationVersion();
}

QString MobileStartupFlow::qtVersion() const
{
	return QString::fromLatin1(qVersion());
}

bool MobileStartupFlow::start()
{
	if (m_running || m_active)
		return false;
	beginSequence();
	return true;
}

void MobileStartupFlow::beginSequence()
{
	m_stageTimer->stop();
	m_minTimer->stop();
	m_fadeTimer->stop();

	m_nextStage = 0;
	m_running = true;
	m_ready = false;
	m_sceneFrameSeen = false;
	m_expectingSceneFrame = false;
	m_handoverStarted = false;
	m_skipRequested = false;
	m_minElapsed = false;
	m_firstFrameSeen = false;
	m_minRemainingMs = kMinimumVisibleMs;
	m_fadeRemainingMs = kFadeDurationMs;
	m_active = true;

	emit activeChanged();
	emit splashShown();
	advanceStage();

}

void MobileStartupFlow::advanceStage()
{
	if (!m_running || m_handoverStarted)
		return;

	switch (m_nextStage) {
	case 0:
		setStatus(QStringLiteral("正在读取配置…"), 0.06);
		break;
	case 1:
		setStatus(QStringLiteral("正在注册设备类型…"), 0.24);
		break;
	case 2:
		setStatus(QStringLiteral("正在载入户型…"), 0.42);
		break;
	case 3:
		setStatus(QStringLiteral("正在初始化音频…"), 0.60);
		break;
	case 4:
		setStatus(QStringLiteral("正在构建三维场景…"), 0.78);
		// Unhide the real interface behind the opaque splash. The next frame
		// genuinely proves the 3D scene and the mobile shell have rendered.
		setMainWindowVisible(true);
		m_expectingSceneFrame = true;
		break;
	default:
		return;
	}

	++m_nextStage;
	if (m_running && m_nextStage < 5)
		scheduleNextStage();
}

void MobileStartupFlow::scheduleNextStage()
{
	if (m_running)
		m_stageTimer->start(0);
}

void MobileStartupFlow::onSceneFrameReady()
{
	if (!m_running || !m_expectingSceneFrame)
		return;
	m_expectingSceneFrame = false;
	m_sceneFrameSeen = true;
	if (!m_ready) {
		m_ready = true;
		setStatus(QStringLiteral("就绪"), 1.0);
	}
	maybeBeginHandover();
}

void MobileStartupFlow::notifySplashPresented()
{
	if (!m_running || m_handoverStarted || m_firstFrameSeen)
		return;
	// Driven by QML after the splash has had its first painted animation
	// tick. Starting the clock in start() let slow first-frame shader setup
	// count against the minimum display time and faded the story out early.
	m_firstFrameSeen = true;
	if (m_applicationActive)
		m_minTimer->start(kMinimumVisibleMs);
}

void MobileStartupFlow::requestSkip()
{
	if (!m_running || m_handoverStarted || m_skipRequested)
		return;
	if (m_soundManager)
		m_soundManager->play(SoundManager::SoundId::Click);
	m_skipRequested = true;
	if (m_stageTimer->isActive())
		m_stageTimer->start(0);
	maybeBeginHandover();
}

void MobileStartupFlow::requestReplay()
{
	if (m_running || m_active || !m_soundManager)
		return;
	m_stageTimer->stop();
	m_minTimer->stop();
	m_fadeTimer->stop();

	setMainWindowVisible(false);
	beginSequence();
}

void MobileStartupFlow::playSplashCue(const QString& cue)
{
	if (!m_running || m_skipRequested || !m_soundManager)
		return;
	if (cue == QLatin1String("connect"))
		m_soundManager->play(SoundManager::SoundId::TabSwitch);
	else if (cue == QLatin1String("ready"))
		m_soundManager->play(SoundManager::SoundId::SceneHome);
}

void MobileStartupFlow::setApplicationActive(bool active)
{
	if (m_applicationActive == active)
		return;
	m_applicationActive = active;
	emit applicationActiveChanged();

	if (!active) {
		if (m_minTimer->isActive()) {
			m_minRemainingMs = qMax(0, m_minTimer->remainingTime());
			m_minTimer->stop();
		}
		if (m_fadeTimer->isActive()) {
			m_fadeRemainingMs = qMax(0, m_fadeTimer->remainingTime());
			m_fadeTimer->stop();
		}
		return;
	}

	if (!m_running)
		return;
	if (m_firstFrameSeen && !m_minElapsed && !m_minTimer->isActive())
		m_minTimer->start(qMax(1, m_minRemainingMs));
	if (m_handoverStarted && !m_fadeTimer->isActive())
		m_fadeTimer->start(qMax(1, m_fadeRemainingMs));
	maybeBeginHandover();
}

void MobileStartupFlow::maybeBeginHandover()
{
	if (!m_running || m_handoverStarted || !m_ready || !m_sceneFrameSeen || !m_applicationActive)
		return;
	if (!m_skipRequested && !m_minElapsed)
		return;
	startHandover();
}

void MobileStartupFlow::startHandover()
{
	if (m_handoverStarted)
		return;
	m_handoverStarted = true;
	m_fadeRemainingMs = kFadeDurationMs;
	emit handoverStarted();
	if (m_applicationActive)
		m_fadeTimer->start(kFadeDurationMs);
}

void MobileStartupFlow::finishHandover()
{
	if (!m_running)
		return;
	m_fadeTimer->stop();
	m_running = false;
	m_handoverStarted = false;
	m_expectingSceneFrame = false;
	m_active = false;
	emit activeChanged();
	emit handoverFinished();
}

void MobileStartupFlow::setStatus(const QString& status, qreal progress)
{
	m_status = status;
	m_progress = qBound<qreal>(0.0, progress, 1.0);
	emit stateChanged();
}

void MobileStartupFlow::setMainWindowVisible(bool visible)
{
	if (m_mainWindowVisible == visible)
		return;
	m_mainWindowVisible = visible;
	emit mainWindowVisibleChanged();
}
