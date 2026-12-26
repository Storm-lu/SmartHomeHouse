#ifndef METEORSHOWERITEM_H
#define METEORSHOWERITEM_H

#include "SkyEffectItem.h"

#include <QMutex>
#include <QRandomGenerator>

#include <array>

// Night-time meteor shower.  Each meteor is a short, thin warm-white streak
// travelling from the upper right to the lower left for 0.6–1.2 seconds.
// Regular meteors appear every 2–6 seconds (at most three on screen); about
// once a minute a burst of three is released over a fraction of a second.
class MeteorShowerItem : public SkyEffectItem
{
	Q_OBJECT
	QML_NAMED_ELEMENT(MeteorShowerItem)
	Q_PROPERTY(int meteorCount READ meteorCount NOTIFY meteorCountChanged FINAL)

public:
	explicit MeteorShowerItem(QQuickItem* parent = nullptr);

	int meteorCount() const;
	// Deterministic simulations in tests; production leaves the random global
	// seed untouched.
	void setRandomSeed(quint32 seed);

signals:
	void meteorCountChanged();

protected:
	void updateEffect(qreal dtSeconds) override;
	void drawEffect(QSGGeometry& geometry, qreal opacity) const override;
	int vertexCapacity() const override;
	void resetEffect() override;

private:
	struct Meteor
	{
		qreal age = 0.0;
		qreal lifetime = 1.0;
		qreal startX = 0.0;
		qreal startY = 0.0;
		qreal dirX = 0.0;
		qreal dirY = 0.0;
		qreal travel = 0.0;
		qreal length = 0.0;
		qreal width = 1.0;
		qreal peakAlpha = 0.7;
	};

	static constexpr int kMaxMeteors = 3;
	static constexpr int kRows = 4;
	static constexpr int kColumns = 3;
	static constexpr int kVerticesPerMeteor = (kRows - 1) * (kColumns - 1) * 6;

	qreal randomBetween(qreal minimum, qreal maximum);
	void resetEffectLocked();
	bool spawnMeteorLocked();

	mutable QMutex m_mutex;
	QRandomGenerator m_rng;
	std::array<Meteor, kMaxMeteors> m_meteors {};
	int m_count = 0;
	qreal m_nextSpawn = 2.0;
	qreal m_burstCooldown = 60.0;
	qreal m_burstGap = 0.0;
	bool m_burstQueued = false;
	int m_burstPending = 0;
};

#endif // METEORSHOWERITEM_H
