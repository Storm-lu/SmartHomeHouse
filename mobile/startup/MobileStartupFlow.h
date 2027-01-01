#pragma once

#include <QObject>
#include <QString>

class QTimer;
class SoundManager;

// Mobile startup coordinator. It exposes the same QML surface as the desktop
// StartupFlow, but the Android UI is a single window with an in-scene overlay.
// Real service construction happens in main.cpp; this object owns the honest
// readiness milestones, minimum display time, skip/replay and handover fade.
class MobileStartupFlow final : public QObject
{
	Q_OBJECT
	Q_PROPERTY(QString status READ status NOTIFY stateChanged)
	Q_PROPERTY(qreal progress READ progress NOTIFY stateChanged)
	Q_PROPERTY(QString version READ version CONSTANT)
	Q_PROPERTY(QString qtVersion READ qtVersion CONSTANT)
	Q_PROPERTY(bool mainWindowVisible READ mainWindowVisible NOTIFY mainWindowVisibleChanged)
	Q_PROPERTY(bool active READ active NOTIFY activeChanged)
	Q_PROPERTY(bool applicationActive READ applicationActive NOTIFY applicationActiveChanged)

public:
	static constexpr int kMinimumVisibleMs = 2600;
	static constexpr int kFadeDurationMs = 320;

	explicit MobileStartupFlow(SoundManager* soundManager, QObject* parent = nullptr);

	bool start();

	QString status() const { return m_status; }
	qreal progress() const { return m_progress; }
	QString version() const;
	QString qtVersion() const;
	bool mainWindowVisible() const { return m_mainWindowVisible; }
	bool active() const { return m_active; }
	bool applicationActive() const { return m_applicationActive; }

	Q_INVOKABLE void requestSkip();
	Q_INVOKABLE void requestReplay();
	Q_INVOKABLE void playSplashCue(const QString& cue);
	Q_INVOKABLE void setApplicationActive(bool active);
	Q_INVOKABLE void notifySplashPresented();

	// Called from the QQuickWindow::frameSwapped connection in main.cpp. The
	// first real frame after the scene is requested is the "就绪" milestone.
	void onSceneFrameReady();

signals:
	void stateChanged();
	void mainWindowVisibleChanged();
	void activeChanged();
	void applicationActiveChanged();
	void splashShown();
	void handoverStarted();
	void handoverFinished();

private:
	void beginSequence();
	void advanceStage();
	void scheduleNextStage();
	void setStatus(const QString& status, qreal progress);
	void setMainWindowVisible(bool visible);
	void maybeBeginHandover();
	void startHandover();
	void finishHandover();

	SoundManager* m_soundManager = nullptr;
	QTimer* m_stageTimer = nullptr;
	QTimer* m_minTimer = nullptr;
	QTimer* m_fadeTimer = nullptr;

	QString m_status;
	qreal m_progress = 0.0;
	bool m_running = false;
	bool m_active = false;
	bool m_ready = false;
	bool m_sceneFrameSeen = false;
	bool m_expectingSceneFrame = false;
	bool m_handoverStarted = false;
	bool m_skipRequested = false;
	bool m_minElapsed = false;
	bool m_firstFrameSeen = false;
	bool m_mainWindowVisible = false;
	bool m_applicationActive = true;
	int m_nextStage = 0;
	int m_minRemainingMs = 0;
	int m_fadeRemainingMs = 0;
};
