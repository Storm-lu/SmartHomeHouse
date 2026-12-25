#include "WallItem.h"

#include <QJsonArray>
#include <QJsonValue>
#include <QtGlobal>

#include <cmath>

namespace
{
	constexpr double kPi = 3.14159265358979323846;
}

WallItem::WallItem(
	const QString& id,
	double startX,
	double startY,
	double endX,
	double endY,
	double thickness,
	double height
)
	: LayoutItem(id, id)
	, m_endX(endX)
	, m_endY(endY)
	, m_thickness(qBound(0.05, thickness, 1.0))
	, m_height(qBound(0.5, height, 6.0))
{
	m_x = startX;
	m_y = startY;
}

double WallItem::endX() const
{
	return m_endX;
}

double WallItem::endY() const
{
	return m_endY;
}

void WallItem::setEnd(double endX, double endY)
{
	m_endX = endX;
	m_endY = endY;
}

void WallItem::setEndpoints(double startX, double startY, double endX, double endY)
{
	m_x = startX;
	m_y = startY;
	m_endX = endX;
	m_endY = endY;
}

double WallItem::thickness() const
{
	return m_thickness;
}

void WallItem::setThickness(double thickness)
{
	m_thickness = qBound(0.05, thickness, 1.0);
}

double WallItem::height() const
{
	return m_height;
}

void WallItem::setHeight(double height)
{
	m_height = qBound(0.5, height, 6.0);
}

double WallItem::length() const
{
	return std::hypot(m_endX - m_x, m_endY - m_y);
}

double WallItem::angleDegrees() const
{
	return std::atan2(m_endY - m_y, m_endX - m_x) * (180.0 / kPi);
}

bool WallItem::isHorizontal(double tolerance) const
{
	return std::abs(m_endY - m_y) <= tolerance;
}

bool WallItem::isVertical(double tolerance) const
{
	return std::abs(m_endX - m_x) <= tolerance;
}

WallProjection WallItem::projectPoint(double px, double py) const
{
	WallProjection proj;
	const double dx = m_endX - m_x;
	const double dy = m_endY - m_y;
	const double lenSq = dx * dx + dy * dy;
	if (lenSq <= 1e-12)
	{
		proj.x = m_x;
		proj.y = m_y;
		proj.distance = std::hypot(px - m_x, py - m_y);
		return proj;
	}

	const double len = std::sqrt(lenSq);
	const double t = ((px - m_x) * dx + (py - m_y) * dy) / lenSq;
	proj.rawOffset = t * len;
	const double clampedT = qBound(0.0, t, 1.0);
	proj.offset = clampedT * len;
	proj.x = m_x + clampedT * dx;
	proj.y = m_y + clampedT * dy;
	proj.distance = std::hypot(px - proj.x, py - proj.y);
	return proj;
}

LayoutPoint WallItem::pointAtOffset(double offset) const
{
	const double len = length();
	if (len <= 1e-9)
		return { m_x, m_y };
	const double t = qBound(0.0, offset / len, 1.0);
	return { m_x + (m_endX - m_x) * t, m_y + (m_endY - m_y) * t };
}

bool WallItem::sharesSameLine(const WallItem& other, double tolerance) const
{
	const double len = length();
	if (len <= tolerance)
		return false;
	const double ux = (m_endX - m_x) / len;
	const double uy = (m_endY - m_y) / len;
	const double perp1 = std::abs((other.m_x - m_x) * (-uy) + (other.m_y - m_y) * ux);
	const double perp2 = std::abs((other.m_endX - m_x) * (-uy) + (other.m_endY - m_y) * ux);
	return perp1 <= tolerance && perp2 <= tolerance;
}

void WallItem::translate(double dx, double dy)
{
	LayoutItem::translate(dx, dy);
	m_endX += dx;
	m_endY += dy;
}

QString WallItem::itemType() const
{
	return QStringLiteral("wall");
}

std::unique_ptr<LayoutItem> WallItem::clone() const
{
	return std::make_unique<WallItem>(*this);
}

QJsonObject WallItem::toJson() const
{
	QJsonObject obj;
	obj.insert(QStringLiteral("id"), m_id);
	obj.insert(QStringLiteral("start"), QJsonArray{ m_x, m_y });
	obj.insert(QStringLiteral("end"), QJsonArray{ m_endX, m_endY });
	obj.insert(QStringLiteral("thickness"), m_thickness);
	obj.insert(QStringLiteral("height"), m_height);
	return obj;
}

bool WallItem::fromJson(const QJsonObject& obj, QString& error)
{
	const QString id = obj.value(QStringLiteral("id")).toString().trimmed();
	if (id.isEmpty())
	{
		error = QStringLiteral("墙体缺少 id");
		return false;
	}
	const QJsonArray startArr = obj.value(QStringLiteral("start")).toArray();
	const QJsonArray endArr = obj.value(QStringLiteral("end")).toArray();
	if (startArr.size() != 2 || endArr.size() != 2)
	{
		error = QStringLiteral("墙体 start/end 必须为包含 2 个数字的数组");
		return false;
	}

	double sx = 0.0, sy = 0.0, ex = 0.0, ey = 0.0;
	if (!readFiniteDouble(startArr.at(0), QStringLiteral("start[0]"), sx, error)
		|| !readFiniteDouble(startArr.at(1), QStringLiteral("start[1]"), sy, error)
		|| !readFiniteDouble(endArr.at(0), QStringLiteral("end[0]"), ex, error)
		|| !readFiniteDouble(endArr.at(1), QStringLiteral("end[1]"), ey, error))
	{
		return false;
	}

	double thickness = LayoutDefaults::kDefaultWallThickness;
	if (obj.contains(QStringLiteral("thickness"))
		&& !readFiniteDouble(obj.value(QStringLiteral("thickness")), QStringLiteral("thickness"), thickness, error))
	{
		return false;
	}

	double height = LayoutDefaults::kDefaultWallHeight;
	if (obj.contains(QStringLiteral("height"))
		&& !readFiniteDouble(obj.value(QStringLiteral("height")), QStringLiteral("height"), height, error))
	{
		return false;
	}

	if (thickness <= 0.0 || thickness > 1.5)
	{
		error = QStringLiteral("墙体厚度应在 0 到 1.5 米之间");
		return false;
	}
	if (height <= 0.0 || height > 8.0)
	{
		error = QStringLiteral("墙体高度应在 0 到 8 米之间");
		return false;
	}

	m_id = id;
	m_name = obj.value(QStringLiteral("name")).toString().trimmed();
	if (m_name.isEmpty())
		m_name = id;
	m_x = sx;
	m_y = sy;
	m_endX = ex;
	m_endY = ey;
	m_thickness = thickness;
	m_height = height;
	return true;
}

LayoutRect WallItem::boundingBox() const
{
	const double halfT = m_thickness * 0.5;
	const double minX = qMin(m_x, m_endX) - halfT;
	const double minY = qMin(m_y, m_endY) - halfT;
	const double maxX = qMax(m_x, m_endX) + halfT;
	const double maxY = qMax(m_y, m_endY) + halfT;
	return { minX, minY, maxX - minX, maxY - minY };
}

bool WallItem::containsPoint(double px, double py, double tolerance) const
{
	const WallProjection proj = projectPoint(px, py);
	return proj.distance <= qMax(m_thickness * 0.5, tolerance);
}

QVariantMap WallItem::toVariantMap() const
{
	QVariantMap map = LayoutItem::toVariantMap();
	map.insert(QStringLiteral("startX"), m_x);
	map.insert(QStringLiteral("startY"), m_y);
	map.insert(QStringLiteral("endX"), m_endX);
	map.insert(QStringLiteral("endY"), m_endY);
	map.insert(QStringLiteral("thickness"), m_thickness);
	map.insert(QStringLiteral("height"), m_height);
	map.insert(QStringLiteral("length"), length());
	map.insert(QStringLiteral("angle"), angleDegrees());
	return map;
}

bool WallItem::applyProperty(const QString& key, const QVariant& value, QString& error)
{
	if (key == QStringLiteral("startX"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("起点 X"), val, error))
			return false;
		m_x = val;
		return true;
	}
	if (key == QStringLiteral("startY"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("起点 Y"), val, error))
			return false;
		m_y = val;
		return true;
	}
	if (key == QStringLiteral("endX"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("终点 X"), val, error))
			return false;
		m_endX = val;
		return true;
	}
	if (key == QStringLiteral("endY"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("终点 Y"), val, error))
			return false;
		m_endY = val;
		return true;
	}
	if (key == QStringLiteral("thickness"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("墙厚"), val, error))
			return false;
		if (val < 0.05 || val > 1.0)
		{
			error = QStringLiteral("墙厚应在 0.05 到 1.0 米之间");
			return false;
		}
		m_thickness = val;
		return true;
	}
	if (key == QStringLiteral("height"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("墙高"), val, error))
			return false;
		if (val < 0.5 || val > 6.0)
		{
			error = QStringLiteral("墙高应在 0.5 到 6.0 米之间");
			return false;
		}
		m_height = val;
		return true;
	}
	return LayoutItem::applyProperty(key, value, error);
}
