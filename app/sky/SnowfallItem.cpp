#include "SnowfallItem.h"

#include <QSGGeometry>
#include <QtGlobal>

#include <cmath>

namespace {
constexpr qreal kMaximumStepSeconds = 0.1;
constexpr qreal kPointerSampleWindowSeconds = 0.12;
constexpr qreal kPointerVelocityDecaySeconds = 0.10;
constexpr int kTopRespawnMargin = 14;
}

SnowfallItem::SnowfallItem(QQuickItem* parent)
	: SkyEffectItem(parent)
	, m_rng(QRandomGenerator::global()->generate())
{
}

int SnowfallItem::flakeCount() const
{
	QMutexLocker locker(&m_mutex);
	return m_count;
}

void SnowfallItem::setRandomSeed(quint32 seed)
{
	{
		QMutexLocker locker(&m_mutex);
		m_rng.seed(seed);
	}
	resetEffect();
}

int SnowfallItem::targetFlakeCount(qreal width, qreal height)
{
	if (!(width > 0.0) || !(height > 0.0))
		return 0;
	const qreal relativeArea = (width * height) / (kReferenceWidth * kReferenceHeight);
	return qBound(1, qRound(kReferenceFlakes * relativeArea), kMaxFlakes);
}

int SnowfallItem::vertexCapacity() const
{
	return kMaxFlakes * kVerticesPerFlake;
}

qreal SnowfallItem::randomBetween(qreal minimum, qreal maximum)
{
	return minimum + (maximum - minimum) * m_rng.generateDouble();
}

void SnowfallItem::initializeFlakeLocked(Flake& flake, int index)
{
	// Far, middle and near layers in a 5:3:2 ratio.  Each layer keeps its own
	// size, brightness, speed and sway range.
	const int bucket = index % 10;
	if (bucket < 5)
		flake.layer = 0;
	else if (bucket < 8)
		flake.layer = 1;
	else
		flake.layer = 2;

	switch (flake.layer) {
	case 0:
		flake.radius = randomBetween(1.0, 1.55);
		flake.alpha = randomBetween(0.35, 0.50);
		flake.fallSpeed = randomBetween(20.0, 34.0);
		flake.swayAmplitude = randomBetween(4.0, 8.0);
		flake.swayFrequency = randomBetween(0.45, 0.80);
		break;
	case 1:
		flake.radius = randomBetween(1.60, 2.25);
		flake.alpha = randomBetween(0.50, 0.67);
		flake.fallSpeed = randomBetween(34.0, 52.0);
		flake.swayAmplitude = randomBetween(6.0, 10.0);
		flake.swayFrequency = randomBetween(0.55, 0.95);
		break;
	default:
		flake.radius = randomBetween(2.30, 3.0);
		flake.alpha = randomBetween(0.68, 0.85);
		flake.fallSpeed = randomBetween(52.0, 70.0);
		flake.swayAmplitude = randomBetween(8.0, 12.0);
		flake.swayFrequency = randomBetween(0.65, 1.10);
		break;
	}

	flake.x = randomBetween(0.0, width());
	flake.y = randomBetween(0.0, height());
	flake.vx = 0.0;
	flake.vy = flake.fallSpeed;
	flake.swayPhase = randomBetween(0.0, kTwoPi);
}

void SnowfallItem::initializePopulationLocked()
{
	const int target = targetFlakeCount(width(), height());
	m_count = target;
	for (int i = 0; i < m_count; ++i)
		initializeFlakeLocked(m_flakes[static_cast<size_t>(i)], i);
	m_initialized = m_count > 0;
	m_lastWidth = width();
	m_lastHeight = height();
}

void SnowfallItem::adaptPopulationLocked()
{
	const qreal newWidth = width();
	const qreal newHeight = height();
	if (!(newWidth > 0.0) || !(newHeight > 0.0)) {
		m_count = 0;
		m_initialized = false;
		m_lastWidth = newWidth;
		m_lastHeight = newHeight;
		return;
	}
	if (!m_initialized)
		return;
	if (!(m_lastWidth > 0.0) || !(m_lastHeight > 0.0)) {
		initializePopulationLocked();
		return;
	}

	const qreal scaleX = newWidth / m_lastWidth;
	const qreal scaleY = newHeight / m_lastHeight;
	for (int i = 0; i < m_count; ++i) {
		Flake& flake = m_flakes[static_cast<size_t>(i)];
		flake.x *= scaleX;
		flake.y *= scaleY;
	}

	const int target = targetFlakeCount(newWidth, newHeight);
	for (int i = m_count; i < target; ++i)
		initializeFlakeLocked(m_flakes[static_cast<size_t>(i)], i);
	m_count = target;
	m_lastWidth = newWidth;
	m_lastHeight = newHeight;
}

void SnowfallItem::respawnAtTopLocked(Flake& flake)
{
	flake.x = randomBetween(0.0, width());
	flake.y = -flake.radius - randomBetween(0.0, static_cast<qreal>(kTopRespawnMargin));
	flake.vx = 0.0;
	flake.vy = flake.fallSpeed;
	flake.swayPhase = randomBetween(0.0, kTwoPi);
}

void SnowfallItem::resetEffect()
{
	int before = 0;
	{
		QMutexLocker locker(&m_mutex);
		before = m_count;
		m_count = 0;
		m_initialized = false;
		m_pointerActive = false;
		m_pointerVelocity = QPointF();
	}
	m_pointerClock.invalidate();
	if (before != 0)
		emit flakeCountChanged();
}

void SnowfallItem::geometryChange(const QRectF& newGeometry, const QRectF& oldGeometry)
{
	QQuickItem::geometryChange(newGeometry, oldGeometry);

	int before = 0;
	int after = 0;
	{
		QMutexLocker locker(&m_mutex);
		before = m_count;
		adaptPopulationLocked();
		m_lastWidth = newGeometry.width();
		m_lastHeight = newGeometry.height();
		after = m_count;
	}
	if (before != after)
		emit flakeCountChanged();
	update();
}

void SnowfallItem::pointerMoved(qreal x, qreal y)
{
	qreal elapsedSeconds = -1.0;
	if (m_pointerClock.isValid())
		elapsedSeconds = static_cast<qreal>(m_pointerClock.nsecsElapsed()) / 1.0e9;
	m_pointerClock.restart();
	applyPointerSample(x, y, elapsedSeconds);
}

void SnowfallItem::clearPointer()
{
	m_pointerClock.invalidate();
	QMutexLocker locker(&m_mutex);
	m_pointerActive = false;
	m_pointerVelocity = QPointF();
}

void SnowfallItem::applyPointerSample(qreal x, qreal y, qreal elapsedSeconds)
{
	QMutexLocker locker(&m_mutex);
	QPointF velocity;
	if (m_pointerActive && elapsedSeconds > 0.0 && elapsedSeconds <= kPointerSampleWindowSeconds) {
		const qreal dx = x - m_pointerX;
		const qreal dy = y - m_pointerY;
		velocity = QPointF(dx / elapsedSeconds, dy / elapsedSeconds);
		const qreal speed = std::hypot(velocity.x(), velocity.y());
		if (speed > kMaxPointerSpeed) {
			const qreal scale = kMaxPointerSpeed / speed;
			velocity.setX(velocity.x() * scale);
			velocity.setY(velocity.y() * scale);
		}
	}
	m_pointerVelocity = velocity;
	m_pointerActive = true;
	m_pointerX = x;
	m_pointerY = y;
}

void SnowfallItem::updateEffect(qreal dtSeconds)
{
	if (!(dtSeconds > 0.0))
		return;
	const qreal dt = qMin(dtSeconds, kMaximumStepSeconds);
	int before = 0;
	int after = 0;
	{
		QMutexLocker locker(&m_mutex);
		before = m_count;
		if (!m_initialized)
			initializePopulationLocked();

		// If the cursor stops, HoverHandler stops producing samples.  Let the
		// wake decay so nearby flakes settle back to their normal fall.
		m_pointerVelocity *= std::exp(-dt / kPointerVelocityDecaySeconds);

		const qreal wakeRadiusSquared = kFollowRadius * kFollowRadius;
		const qreal settleFraction = dt / kSettleSeconds;
		for (int i = 0; i < m_count; ++i) {
			Flake& flake = m_flakes[static_cast<size_t>(i)];
			if (m_pointerActive) {
				const qreal dx = flake.x - m_pointerX;
				const qreal dy = flake.y - m_pointerY;
				const qreal distanceSquared = dx * dx + dy * dy;
				if (distanceSquared < wakeRadiusSquared) {
					const qreal closeness = 1.0 - std::sqrt(distanceSquared) / kFollowRadius;
					const qreal weight = closeness * closeness;
					const qreal influence = weight * kFollowStrength * dt;
					flake.vx += (m_pointerVelocity.x() - flake.vx) * influence;
					flake.vy += (m_pointerVelocity.y() - flake.vy) * influence;
				}
			}
			flake.vx += (0.0 - flake.vx) * settleFraction;
			flake.vy += (flake.fallSpeed - flake.vy) * settleFraction;
			flake.swayPhase += flake.swayFrequency * dt;
			flake.x += (flake.vx + std::cos(flake.swayPhase) * flake.swayAmplitude) * dt;
			flake.y += flake.vy * dt;

			if (flake.y - flake.radius > height()) {
				respawnAtTopLocked(flake);
				continue;
			}
			if (flake.x < -flake.radius)
				flake.x += width() + flake.radius * 2.0;
			else if (flake.x > width() + flake.radius)
				flake.x -= width() + flake.radius * 2.0;
		}
		after = m_count;
	}
	if (before != after)
		emit flakeCountChanged();
}

void SnowfallItem::drawEffect(QSGGeometry& geometry, qreal opacity) const
{
	QSGGeometry::ColoredPoint2D* vertices = geometry.vertexDataAsColoredPoint2D();
	if (!vertices)
		return;
	const int capacity = vertexCapacity();
	int written = 0;

	QMutexLocker locker(&m_mutex);
	if (opacity > 0.0) {
		for (int i = 0; i < m_count; ++i) {
			const Flake& flake = m_flakes[static_cast<size_t>(i)];
			const qreal alpha = qBound(0.0, flake.alpha * opacity, 1.0);
			const int alphaByte = qBound(0, qRound(alpha * 255.0), 255);
			if (alphaByte <= 0)
				continue;
			// Icemilk white, premultiplied for QSGVertexColorMaterial.
			const uchar red = static_cast<uchar>((245 * alphaByte + 127) / 255);
			const uchar green = static_cast<uchar>((249 * alphaByte + 127) / 255);
			const uchar blue = static_cast<uchar>(alphaByte);
			const uchar a = static_cast<uchar>(alphaByte);
			const float centerX = static_cast<float>(flake.x);
			const float centerY = static_cast<float>(flake.y);

			for (int segment = 0; segment < kSegments; ++segment) {
				if (written + 3 > capacity)
					break;
				const qreal angle0 = kTwoPi * static_cast<qreal>(segment) / kSegments;
				const qreal angle1 = kTwoPi * static_cast<qreal>(segment + 1) / kSegments;
				const float x0 = static_cast<float>(flake.x + std::cos(angle0) * flake.radius);
				const float y0 = static_cast<float>(flake.y + std::sin(angle0) * flake.radius);
				const float x1 = static_cast<float>(flake.x + std::cos(angle1) * flake.radius);
				const float y1 = static_cast<float>(flake.y + std::sin(angle1) * flake.radius);

				// Bright centre fading smoothly to a fully transparent round rim.
				// Vertex colours are interpolated by the scene graph, so the soft
				// edge costs no texture and stays crisp at every window size.
				vertices[written++].set(centerX, centerY, red, green, blue, a);
				vertices[written++].set(x0, y0, 0, 0, 0, 0);
				vertices[written++].set(x1, y1, 0, 0, 0, 0);
			}
		}
	}
	while (written < capacity)
		vertices[written++].set(-1000.0f, -1000.0f, 0, 0, 0, 0);
}
