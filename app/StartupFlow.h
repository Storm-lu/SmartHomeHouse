#pragma once

#include <QElapsedTimer>
#include <QObject>
#include <QPointer>
#include <QQuickWindow>
#include <QString>
#include <QWindow>

#include <memory>

class HouseEditorController;
class HouseLibraryController;
class QQmlApplicationEngine;
class QAbstractAnimation;
class QTimer;
class SkySettings;
class SmartHomeController;
class SoundManager;

// Orchestrates the native splash window and the lazily-created main window.
// Heavy services are initialised at the same real beats the splash reports,
// so the progress text is always honest while the sketch-to-render reveal and
// the minimum display time remain purely presentational.
class StartupFlow : public QObject
{
	Q_OBJECT
	Q_PROPERTY(QString status READ status NOTIFY stateChanged)
	Q_PROPERTY(qreal progress READ progress NOTIFY stateChanged)
	Q_PROPERTY(QString version READ version CONSTANT)
	Q_PROPERTY(QString qtVersion READ qtVersion CONSTANT)
	Q_PROPERTY(bool mainWindowVisible READ mainWindowVisible NOTIFY mainWindowVisibleChanged)

public:
	explicit StartupFlow(QObject* parent = nullptr);
	~StartupFlow() override;

	bool start();

	QString status() const { return m_status; }
	qreal progress() const { return m_progress; }
	QString version() const;
	QString qtVersion() const;
	bool mainWindowVisible() const { return m_mainWindowVisible; }

	Q_INVOKABLE void requestSkip();
	Q_INVOKABLE void requestReplay();
	Q_INVOKABLE void playSplashCue(const QString& cue);

signals:
	void stateChanged();
	void mainWindowVisibleChanged();
	void splashShown();
	void handoverFinished();

private:
	void beginSequence();
	void advanceStage();
	void scheduleNextStage();
	void ensureSettings();
	void ensureController();
	void ensureHouses();
	void ensureAudio();
	void loadMainWindow();
	void onMainFrameSwapped();
	void maybeBeginHandover();
	void startHandover();
	void finishHandover();
	void activateMainWindow();
	void fail(const QString& reason);

	void setStatus(const QString& status, qreal progress);
	void setMainWindowVisible(bool visible);

	static void centerOnPrimaryScreen(QWindow* window);

	std::unique_ptr<SkySettings> m_settings;
	std::unique_ptr<SmartHomeController> m_controller;
	std::unique_ptr<HouseLibraryController> m_houseLibrary;
	std::unique_ptr<HouseEditorController> m_houseEditor;
	std::unique_ptr<SoundManager> m_soundManager;
	std::unique_ptr<QQmlApplicationEngine> m_engine;

	QPointer<QWindow> m_splashWindow;
	QPointer<QQuickWindow> m_mainWindow;
	QTimer* m_stageTimer = nullptr;
	QTimer* m_handoverTimer = nullptr;
	QAbstractAnimation* m_handoverAnimation = nullptr;
	QElapsedTimer m_shownAt;

	QString m_status;
	qreal m_progress = 0.0;
	bool m_running = false;
	bool m_ready = false;
	bool m_frameSeen = false;
	bool m_expectingMainFrame = false;
	bool m_handoverStarted = false;
	bool m_skipRequested = false;
	bool m_mainWindowVisible = false;
	int m_nextStage = 0;
};
