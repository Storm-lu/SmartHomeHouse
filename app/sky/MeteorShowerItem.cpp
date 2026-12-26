#include "MeteorShowerItem.h"

#include <QColor>
#include <QSGGeometry>
#include <QtGlobal>
#include <QtMath>

#include <algorithm>
#include <cmath>

namespace {
constexpr qreal kFadeInFraction = 0.18;
constexpr qreal kFadeOutFraction = 0.42;
constexpr qreal kMinSpawnInterval = 2.0;
constexpr qreal kMaxSpawnInterval = 6.0;
constexpr qreal kMinBurstCooldown = 48.0;
constexpr qreal kMaxBurstCooldown = 72.0;
constexpr qreal kFirstSpawnMinimum = 1.6;
constexpr qreal kFirstSpawnMaximum = 3.0;
constexpr qreal kSpawnMargin = 8.0;
constexpr qreal kMeteorLengthMin = 80.0;
constexpr qreal kMeteorLengthMax = 180.0;
constexpr qreal kMeteorAngleMin = 25.0;
constexpr qreal kMeteorAngleMax = 40.0;
constexpr qreal kMeteorLifetimeMin = 0.6;
constexpr qreal kMeteorLifetimeMax = 1.2;
constexpr qreal kMeteorSpeedMin = 300.0;
constexpr qreal kMeteorSpeedMax = 500.0;
constexpr qreal kMeteorWidthMin = 1.0;
constexpr qreal kMeteorWidthMax = 2.0;
constexpr qreal kMeteorPeakAlphaMin = 0.62;
constexpr qreal kMeteorPeakAlphaMax = 0.74;
constexpr qreal kMinBurstGap = 0.08;
constexpr qreal kMaxBurstGap = 0.16;

qreal smoothStep01(qreal value)
{
	const qreal t = qBound(0.0, value, 1.0);
	return t * t * (3.0 - 2.0 * t);
}
}

MeteorShowerItem::MeteorShowerItem(QQuickItem* parent)
	: SkyEffectItem(parent)
	, m_rng(QRandomGenerator::global()->generate())
{
	resetEffectLocked();
}

int MeteorShowerItem::meteorCount() const
{
	QMutexLocker locker(&m_mutex);
	return m_count;
}

void MeteorShowerItem::setRandomSeed(quint32 seed)
{
	{
		QMutexLocker locker(&m_mutex);
		m_rng.seed(seed);
	}
	resetEffect();
}

qreal MeteorShowerItem::randomBetween(qreal minimum, qreal maximum)
{
	return minimum + (maximum - minimum) * m_rng.generateDouble();
}

int MeteorShowerItem::vertexCapacity() const
{
	return kMaxMeteors * kVerticesPerMeteor;
}

void MeteorShowerItem::resetEffectLocked()
{
	m_count = 0;
	m_nextSpawn = randomBetween(kFirstSpawnMinimum, kFirstSpawnMaximum);
	m_burstCooldown = randomBetween(kMinBurstCooldown, kMaxBurstCooldown);
	m_burstGap = 0.0;
	m_burstQueued = false;
	m_burstPending = 0;
}

void MeteorShowerItem::resetEffect()
{
	int before = 0;
	{
		QMutexLocker locker(&m_mutex);
		before = m_count;
		resetEffectLocked();
	}
	if (before != 0)
		emit meteorCountChanged();
}

bool MeteorShowerItem::spawnMeteorLocked()
{
	if (m_count >= kMaxMeteors)
		return false;

	const qreal w = width();
	const qreal h = height();
	if (!(w > 0.0) || !(h > 0.0))
		return false;

	// Try a few parameter sets: a very small sky region may not fit the longest
	// possible streak, but shorter ones still can.
	for (int attempt = 0; attempt < 8; ++attempt) {
		const qreal angleDegrees = randomBetween(kMeteorAngleMin, kMeteorAngleMax);
		const qreal angle = qDegreesToRadians(angleDegrees);
		const qreal cosAngle = qCos(angle);
		const qreal sinAngle = qSin(angle);
		const qreal length = randomBetween(kMeteorLengthMin, kMeteorLengthMax);
		const qreal lifetime = randomBetween(kMeteorLifetimeMin, kMeteorLifetimeMax);
		const qreal speed = randomBetween(kMeteorSpeedMin, kMeteorSpeedMax);
		const qreal travel = speed * lifetime;

		// The tail starts in the upper half, heading down-left.  Every pixel of
		// the streak stays inside the item for the whole lifetime.
		const qreal minX = kSpawnMargin + travel * cosAngle;
		const qreal maxX = w - kSpawnMargin - length * cosAngle;
		const qreal minY = kSpawnMargin + length * sinAngle;
		const qreal maxY = qMin(h * 0.5, h - kSpawnMargin - travel * sinAngle);
		if (maxX <= minX || maxY <= minY)
			continue;

		Meteor& meteor = m_meteors[static_cast<size_t>(m_count)];
		meteor.age = 0.0;
		meteor.lifetime = lifetime;
		meteor.startX = randomBetween(minX, maxX);
		meteor.startY = randomBetween(minY, maxY);
		meteor.dirX = -cosAngle;
		meteor.dirY = sinAngle;
		meteor.travel = travel;
		meteor.length = length;
		meteor.width = randomBetween(kMeteorWidthMin, kMeteorWidthMax);
		meteor.peakAlpha = randomBetween(kMeteorPeakAlphaMin, kMeteorPeakAlphaMax);
		++m_count;
		return true;
	}
	return false;
}

void MeteorShowerItem::updateEffect(qreal dtSeconds)
{
	int before = 0;
	int after = 0;
	{
		QMutexLocker locker(&m_mutex);
		before = m_count;

		for (int i = m_count - 1; i >= 0; --i) {
			Meteor& meteor = m_meteors[static_cast<size_t>(i)];
			meteor.age += dtSeconds;
			if (meteor.age >= meteor.lifetime) {
				m_meteors[static_cast<size_t>(i)] = m_meteors[static_cast<size_t>(m_count - 1)];
				--m_count;
			}
		}

		// While fading out existing streaks finish their flight, but no new
		// ones are launched and the schedule is frozen.
		if (isActive()) {
			if (m_burstPending == 0) {
				if (!m_burstQueued) {
					m_burstCooldown -= dtSeconds;
					if (m_burstCooldown <= 0.0)
						m_burstQueued = true;
				}
				m_nextSpawn -= dtSeconds;
				if (m_nextSpawn <= 0.0 && m_count < kMaxMeteors) {
					if (m_burstQueued) {
						// A burst replaces the next regular slot, so gaps
						// between separate showers stay at 2–6 seconds.
						m_burstQueued = false;
						m_burstCooldown = randomBetween(kMinBurstCooldown, kMaxBurstCooldown);
						m_burstPending = kMaxMeteors;
						m_burstGap = 0.0;
					} else if (spawnMeteorLocked()) {
						m_nextSpawn = randomBetween(kMinSpawnInterval, kMaxSpawnInterval);
					}
				}
			}

			if (m_burstPending > 0) {
				m_burstGap -= dtSeconds;
				while (m_burstPending > 0 && m_burstGap <= 0.0 && m_count < kMaxMeteors) {
					if (!spawnMeteorLocked()) {
						m_burstGap = 0.05;
						break;
					}
					--m_burstPending;
					if (m_burstPending > 0)
						m_burstGap += randomBetween(kMinBurstGap, kMaxBurstGap);
				}
				if (m_burstPending == 0)
					m_nextSpawn = randomBetween(kMinSpawnInterval, kMaxSpawnInterval);
			}
		}
		after = m_count;
	}
	if (before != after)
		emit meteorCountChanged();
}

void MeteorShowerItem::drawEffect(QSGGeometry& geometry, qreal opacity) const
{
	QSGGeometry::ColoredPoint2D* vertices = geometry.vertexDataAsColoredPoint2D();
	if (!vertices)
		return;
	const int capacity = vertexCapacity();
	int written = 0;

	// Four rows along the streak (transparent tail -> bright head) and three
	// columns across it (transparent edges -> bright core).
	constexpr qreal alongFraction[kRows] = { 0.0, 0.34, 0.70, 1.0 };
	constexpr qreal rowAlpha[kRows] = { 0.0, 0.22, 0.60, 1.0 };
	constexpr qreal acrossFraction[kColumns] = { -1.0, 0.0, 1.0 };
	constexpr qreal columnAlpha[kColumns] = { 0.0, 1.0, 0.0 };

	struct LocalVertex
	{
		qreal x = 0.0;
		qreal y = 0.0;
		qreal alpha = 0.0;
	};

	QMutexLocker locker(&m_mutex);
	if (opacity > 0.0) {
		for (int index = 0; index < m_count; ++index) {
			const Meteor& meteor = m_meteors[static_cast<size_t>(index)];
			const qreal progress = qBound(0.0, meteor.age / meteor.lifetime, 1.0);
			const qreal fadeIn = smoothStep01(meteor.age / (meteor.lifetime * kFadeInFraction));
			const qreal fadeOut = smoothStep01((meteor.lifetime - meteor.age) / (meteor.lifetime * kFadeOutFraction));
			const qreal alpha = meteor.peakAlpha * fadeIn * fadeOut * opacity;
			if (alpha <= 0.0)
				continue;

			const qreal headX = meteor.startX + meteor.dirX * meteor.travel * progress;
			const qreal headY = meteor.startY + meteor.dirY * meteor.travel * progress;
			const qreal tailX = headX - meteor.dirX * meteor.length;
			const qreal tailY = headY - meteor.dirY * meteor.length;
			// Perpendicular to the direction of travel.
			const qreal normalX = -meteor.dirY;
			const qreal normalY = meteor.dirX;
			const qreal halfWidth = meteor.width * 0.5;

			LocalVertex grid[kRows * kColumns];
			for (int row = 0; row < kRows; ++row) {
				const qreal along = alongFraction[row];
				const qreal centerX = tailX + (headX - tailX) * along;
				const qreal centerY = tailY + (headY - tailY) * along;
				for (int column = 0; column < kColumns; ++column) {
					const qreal across = acrossFraction[column] * halfWidth;
					LocalVertex& vertex = grid[row * kColumns + column];
					vertex.x = centerX + normalX * across;
					vertex.y = centerY + normalY * across;
					vertex.alpha = alpha * rowAlpha[row] * columnAlpha[column];
				}
			}

			const auto emitVertex = [&](const LocalVertex& point) {
				if (written >= capacity)
					return;
				int a = qBound(0, qRound(point.alpha * 255.0), 255);
				const uchar alphaByte = static_cast<uchar>(a);
				// QSGVertexColorMaterial expects premultiplied colours.  Warm
				// white: (255, 248, 232) * alpha.
				const uchar red = alphaByte;
				const uchar green = static_cast<uchar>((248 * a + 127) / 255);
				const uchar blue = static_cast<uchar>((232 * a + 127) / 255);
				vertices[written++].set(static_cast<float>(point.x), static_cast<float>(point.y), red, green, blue, alphaByte);
			};

			for (int row = 0; row < kRows - 1; ++row) {
				for (int column = 0; column < kColumns - 1; ++column) {
					const LocalVertex& tl = grid[row * kColumns + column];
					const LocalVertex& tr = grid[row * kColumns + column + 1];
					const LocalVertex& bl = grid[(row + 1) * kColumns + column];
					const LocalVertex& br = grid[(row + 1) * kColumns + column + 1];
					emitVertex(tl);
					emitVertex(tr);
					emitVertex(bl);
					emitVertex(tr);
					emitVertex(br);
					emitVertex(bl);
				}
			}
		}
	}

	while (written < capacity)
		vertices[written++].set(-1000.0f, -1000.0f, 0, 0, 0, 0);
}
