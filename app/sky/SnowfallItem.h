#ifndef SNOWFALLITEM_H
#define SNOWFALLITEM_H

#include "SkyEffectItem.h"

#include <QElapsedTimer>
#include <QMutex>
#include <QPointF>
#include <QRandomGenerator>

#include <array>

class TestSky;

// Gentle winter snowfall above the scenic views.  A fixed pool of up to 300
// particles is simulated from real elapsed time and rendered as soft radial
// fans: no QML objects are created per flake.  The pointer acts like a breeze
// by blending nearby flakes' velocity toward the measured pointer velocity;
// there is no positional attraction, so flakes never pile up on the cursor.
class SnowfallItem : public SkyEffectItem
{
	Q_OBJECT
	QML_NAMED_ELEMENT(SnowfallItem)
	Q_PROPERTY(int flakeCount READ flakeCount NOTIFY flakeCountChanged FINAL)

public:
	explicit SnowfallItem(QQuickItem* parent = nullptr);

	int flakeCount() const;
	// Deterministic simulations in tests; production leaves the global random
	// stream alone.
	void setRandomSeed(quint32 seed);

	// QML calls these from a passive HoverHandler.  Coordinates are local to
	// the item; pointerMoved derives the pointer's velocity from real time.
	Q_INVOKABLE void pointerMoved(qreal x, qreal y);
	Q_INVOKABLE void clearPointer();

signals:
	void flakeCountChanged();

protected:
	void updateEffect(qreal dtSeconds) override;
	void drawEffect(QSGGeometry& geometry, qreal opacity) const override;
	int vertexCapacity() const override;
	void resetEffect() override;
	void geometryChange(const QRectF& newGeometry, const QRectF& oldGeometry) override;

private:
	friend class TestSky;

	struct Flake
	{
		qreal x = 0.0;
		qreal y = 0.0;
		qreal radius = 1.0;
		qreal alpha = 0.5;
		qreal fallSpeed = 30.0;
		qreal vx = 0.0;
		qreal vy = 30.0;
		qreal swayPhase = 0.0;
		qreal swayFrequency = 0.7;
		qreal swayAmplitude = 6.0;
		int layer = 0;
	};

	static constexpr int kMaxFlakes = 300;
	static constexpr int kSegments = 12;
	static constexpr int kVerticesPerFlake = kSegments * 3;
	static constexpr qreal kReferenceWidth = 1920.0;
	static constexpr qreal kReferenceHeight = 1080.0;
	static constexpr qreal kReferenceFlakes = 200.0;
	static constexpr qreal kFollowRadius = 130.0;
	static constexpr qreal kMaxPointerSpeed = 900.0;
	static constexpr qreal kFollowStrength = 9.0;
	static constexpr qreal kSettleSeconds = 0.6;
	static constexpr qreal kTwoPi = 6.28318530717958647692;

	static int targetFlakeCount(qreal width, qreal height);

	qreal randomBetween(qreal minimum, qreal maximum);
	void initializePopulationLocked();
	void adaptPopulationLocked();
	void initializeFlakeLocked(Flake& flake, int index);
	void respawnAtTopLocked(Flake& flake);
	void applyPointerSample(qreal x, qreal y, qreal elapsedSeconds);

	mutable QMutex m_mutex;
	QRandomGenerator m_rng;
	std::array<Flake, kMaxFlakes> m_flakes {};
	int m_count = 0;
	bool m_initialized = false;
	qreal m_lastWidth = 0.0;
	qreal m_lastHeight = 0.0;

	QElapsedTimer m_pointerClock;
	bool m_pointerActive = false;
	qreal m_pointerX = 0.0;
	qreal m_pointerY = 0.0;
	QPointF m_pointerVelocity;
};

#endif // SNOWFALLITEM_H
