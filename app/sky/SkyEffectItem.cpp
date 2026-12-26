#include "SkyEffectItem.h"

#include <QQuickWindow>
#include <QSGGeometry>
#include <QSGGeometryNode>
#include <QSGVertexColorMaterial>
#include <QtGlobal>

namespace {
constexpr int kFrameIntervalMs = 16;
constexpr qreal kMaxFrameStepSeconds = 0.1;
}

SkyEffectItem::SkyEffectItem(QQuickItem* parent)
	: QQuickItem(parent)
{
	setFlag(QQuickItem::ItemHasContents, true);
	// Purely decorative: never intercept drawing, hover or drag input.
	setAcceptedMouseButtons(Qt::NoButton);
	setAcceptHoverEvents(false);

	m_timer.setTimerType(Qt::PreciseTimer);
	m_timer.setInterval(kFrameIntervalMs);
	connect(&m_timer, &QTimer::timeout, this, &SkyEffectItem::tick);
	connect(this, &QQuickItem::windowChanged, this, &SkyEffectItem::handleWindowChanged);
}

SkyEffectItem::~SkyEffectItem()
{
	m_timer.stop();
}

void SkyEffectItem::setActive(bool active)
{
	if (m_active == active)
		return;
	m_active = active;
	emit activeChanged();

	if (m_fadeDuration <= 0) {
		const qreal target = m_active ? 1.0 : 0.0;
		if (m_fadeLevel != target) {
			m_fadeLevel = target;
			emit effectOpacityChanged();
		}
		if (!m_active) {
			resetEffect();
			update();
		}
	}
	refreshTimer();
	update();
}

void SkyEffectItem::setPaused(bool paused)
{
	if (m_paused == paused)
		return;
	m_paused = paused;
	emit pausedChanged();
	if (paused)
		m_timer.stop();
	else
		refreshTimer();
}

void SkyEffectItem::setFadeDuration(int milliseconds)
{
	const int bounded = qMax(0, milliseconds);
	if (m_fadeDuration == bounded)
		return;
	m_fadeDuration = bounded;
	emit fadeDurationChanged();

	if (m_fadeDuration == 0) {
		const qreal target = m_active ? 1.0 : 0.0;
		if (m_fadeLevel != target) {
			m_fadeLevel = target;
			emit effectOpacityChanged();
		}
		if (!m_active) {
			resetEffect();
			update();
		}
		refreshTimer();
	}
}

void SkyEffectItem::advance(qreal seconds)
{
	if (m_paused || seconds <= 0.0)
		return;

	const qreal target = m_active ? 1.0 : 0.0;
	const qreal previous = m_fadeLevel;
	if (m_fadeDuration <= 0) {
		m_fadeLevel = target;
	} else {
		const qreal step = seconds * 1000.0 / static_cast<qreal>(m_fadeDuration);
		if (m_fadeLevel < target)
			m_fadeLevel = qMin(target, m_fadeLevel + step);
		else if (m_fadeLevel > target)
			m_fadeLevel = qMax(target, m_fadeLevel - step);
	}
	if (m_fadeLevel != previous)
		emit effectOpacityChanged();

	if (!m_active && m_fadeLevel <= 0.0) {
		resetEffect();
		update();
		refreshTimer();
		return;
	}

	updateEffect(seconds);
	update();
	refreshTimer();
}

void SkyEffectItem::handleWindowChanged(QQuickWindow* window)
{
	if (m_connectedWindow == window)
		return;
	disconnect(m_windowVisibleConnection);
	disconnect(m_windowVisibilityConnection);
	disconnect(m_windowStateConnection);
	m_connectedWindow = window;
	if (window) {
		m_windowVisibleConnection = connect(window, &QWindow::visibleChanged, this, &SkyEffectItem::refreshTimer);
		m_windowVisibilityConnection = connect(window, &QWindow::visibilityChanged, this, &SkyEffectItem::refreshTimer);
		m_windowStateConnection = connect(window, &QWindow::windowStateChanged, this, &SkyEffectItem::refreshTimer);
	}
	refreshTimer();
}

bool SkyEffectItem::windowAllowsRendering() const
{
	const QQuickWindow* w = window();
	if (!w || !w->isVisible())
		return false;
	if (w->visibility() == QWindow::Minimized)
		return false;
	return (w->windowState() & Qt::WindowMinimized) == 0;
}

void SkyEffectItem::refreshTimer()
{
	const bool shouldRun = windowAllowsRendering() && !m_paused && (m_active || m_fadeLevel > 0.0);
	if (shouldRun) {
		if (!m_timer.isActive()) {
			m_clock.restart();
			m_timer.start();
		}
	} else if (m_timer.isActive()) {
		m_timer.stop();
	}
}

void SkyEffectItem::tick()
{
	if (!m_clock.isValid()) {
		m_clock.start();
		return;
	}
	const qreal elapsed = static_cast<qreal>(m_clock.nsecsElapsed()) / 1.0e9;
	m_clock.restart();
	if (!windowAllowsRendering())
		return;
	const qreal dt = qBound(0.0, elapsed, kMaxFrameStepSeconds);
	if (dt > 0.0)
		advance(dt);
}

QSGNode* SkyEffectItem::updatePaintNode(QSGNode* oldNode, UpdatePaintNodeData*)
{
	QSGGeometryNode* node = static_cast<QSGGeometryNode*>(oldNode);
	if (!node) {
		node = new QSGGeometryNode;
		QSGGeometry* geometry = new QSGGeometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), vertexCapacity());
		geometry->setDrawingMode(QSGGeometry::DrawTriangles);
		geometry->setVertexDataPattern(QSGGeometry::DynamicPattern);
		node->setGeometry(geometry);
		node->setFlag(QSGNode::OwnsGeometry);
		node->setMaterial(new QSGVertexColorMaterial);
		node->setFlag(QSGNode::OwnsMaterial);
	}

	QSGGeometry* geometry = node->geometry();
	const int capacity = vertexCapacity();
	if (geometry->vertexCount() != capacity)
		geometry->allocate(capacity);
	drawEffect(*geometry, m_fadeLevel);
	geometry->markVertexDataDirty();
	node->markDirty(QSGNode::DirtyGeometry);
	return node;
}
