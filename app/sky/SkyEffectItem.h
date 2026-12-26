#ifndef SKYEFFECTITEM_H
#define SKYEFFECTITEM_H

#include <QElapsedTimer>
#include <QMetaObject>
#include <QQuickItem>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

class QSGGeometry;
class QSGNode;
class QQuickWindow;
struct UpdatePaintNodeData;

// Shared render/clock/fade machinery for light-weight, non-interactive sky
// effects.  A subclass only owns its particle model and emits vertex-coloured
// triangles through updatePaintNode(); no QML or per-particle objects exist.
//
// Time is measured with QElapsedTimer and clamped before it reaches the
// simulation.  The timer is stopped while paused, disabled or while the
// hosting window is hidden/minimised, so a background window does no work.
class SkyEffectItem : public QQuickItem
{
	Q_OBJECT
	QML_ANONYMOUS
	Q_PROPERTY(bool active READ isActive WRITE setActive NOTIFY activeChanged FINAL)
	Q_PROPERTY(bool paused READ isPaused WRITE setPaused NOTIFY pausedChanged FINAL)
	Q_PROPERTY(int fadeDuration READ fadeDuration WRITE setFadeDuration NOTIFY fadeDurationChanged FINAL)
	Q_PROPERTY(qreal effectOpacity READ effectOpacity NOTIFY effectOpacityChanged FINAL)

public:
	explicit SkyEffectItem(QQuickItem* parent = nullptr);
	~SkyEffectItem() override;

	bool isActive() const { return m_active; }
	void setActive(bool active);
	bool isPaused() const { return m_paused; }
	void setPaused(bool paused);
	int fadeDuration() const { return m_fadeDuration; }
	void setFadeDuration(int milliseconds);
	qreal effectOpacity() const { return m_fadeLevel; }

	// Advances the effect with an explicit, already-clamped time step.  The QML
	// scene uses the real window clock; tests call this directly so they never
	// depend on timers.
	Q_INVOKABLE void advance(qreal seconds);

signals:
	void activeChanged();
	void pausedChanged();
	void fadeDurationChanged();
	void effectOpacityChanged();

protected:
	virtual void updateEffect(qreal dtSeconds) = 0;
	virtual void drawEffect(QSGGeometry& geometry, qreal opacity) const = 0;
	virtual int vertexCapacity() const = 0;
	virtual void resetEffect() = 0;

	QSGNode* updatePaintNode(QSGNode* oldNode, UpdatePaintNodeData* updateInfo) override;

private:
	void handleWindowChanged(QQuickWindow* window);
	void refreshTimer();
	void tick();
	bool windowAllowsRendering() const;

	QTimer m_timer;
	QElapsedTimer m_clock;
	bool m_active = false;
	bool m_paused = false;
	int m_fadeDuration = 600;
	qreal m_fadeLevel = 0.0;
	QQuickWindow* m_connectedWindow = nullptr;
	QMetaObject::Connection m_windowVisibleConnection;
	QMetaObject::Connection m_windowVisibilityConnection;
	QMetaObject::Connection m_windowStateConnection;
};

#endif // SKYEFFECTITEM_H
