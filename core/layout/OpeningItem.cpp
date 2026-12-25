#include "OpeningItem.h"

#include <QtGlobal>

#include <cmath>

OpeningItem::OpeningItem(
	const QString& id,
	const QString& kind,
	const QString& wallId,
	double offset,
	double width,
	double height,
	double sill
)
	: LayoutItem(id, kind == QStringLiteral("window") ? QStringLiteral("窗") : QStringLiteral("门"))
	, m_kind(kind == QStringLiteral("window") ? QStringLiteral("window") : QStringLiteral("door"))
	, m_wallId(wallId.trimmed())
	, m_offset(qMax(0.0, offset))
	, m_width(qMax(0.3, width))
	, m_height(qMax(0.3, height))
	, m_sill(m_kind == QStringLiteral("window") ? qMax(0.0, sill) : 0.0)
{}

QString OpeningItem::kind() const
{
	return m_kind;
}

void OpeningItem::setKind(const QString& kind)
{
	m_kind = (kind == QStringLiteral("window")) ? QStringLiteral("window") : QStringLiteral("door");
	if (m_kind == QStringLiteral("door"))
		m_sill = 0.0;
}

QString OpeningItem::wallId() const
{
	return m_wallId;
}

void OpeningItem::setWallId(const QString& wallId)
{
	m_wallId = wallId.trimmed();
}

double OpeningItem::offset() const
{
	return m_offset;
}

void OpeningItem::setOffset(double offset)
{
	m_offset = qMax(0.0, offset);
}

double OpeningItem::width() const
{
	return m_width;
}

void OpeningItem::setWidth(double width)
{
	m_width = qMax(0.2, width);
}

double OpeningItem::height() const
{
	return m_height;
}

void OpeningItem::setHeight(double height)
{
	m_height = qMax(0.2, height);
}

double OpeningItem::sill() const
{
	return m_sill;
}

void OpeningItem::setSill(double sill)
{
	m_sill = isDoor() ? 0.0 : qMax(0.0, sill);
}

double OpeningItem::endOffset() const
{
	return m_offset + m_width;
}

bool OpeningItem::isDoor() const
{
	return m_kind == QStringLiteral("door");
}

bool OpeningItem::isWindow() const
{
	return m_kind == QStringLiteral("window");
}

QString OpeningItem::itemType() const
{
	return QStringLiteral("opening");
}

std::unique_ptr<LayoutItem> OpeningItem::clone() const
{
	return std::make_unique<OpeningItem>(*this);
}

QJsonObject OpeningItem::toJson() const
{
	QJsonObject obj;
	obj.insert(QStringLiteral("id"), m_id);
	obj.insert(QStringLiteral("wallId"), m_wallId);
	obj.insert(QStringLiteral("type"), m_kind);
	obj.insert(QStringLiteral("offset"), m_offset);
	obj.insert(QStringLiteral("width"), m_width);
	obj.insert(QStringLiteral("height"), m_height);
	obj.insert(QStringLiteral("sill"), m_sill);
	if (!m_name.isEmpty())
		obj.insert(QStringLiteral("name"), m_name);
	return obj;
}

bool OpeningItem::fromJson(const QJsonObject& obj, QString& error)
{
	const QString id = obj.value(QStringLiteral("id")).toString().trimmed();
	const QString wallId = obj.value(QStringLiteral("wallId")).toString().trimmed();
	const QString kind = obj.value(QStringLiteral("type")).toString().trimmed().toLower();
	if (id.isEmpty() || wallId.isEmpty())
	{
		error = QStringLiteral("门窗缺少 id 或 wallId");
		return false;
	}
	if (kind != QStringLiteral("door") && kind != QStringLiteral("window"))
	{
		error = QStringLiteral("门窗类型必须是 door 或 window");
		return false;
	}

	double offset = 0.0;
	double width = kind == QStringLiteral("window")
		? LayoutDefaults::kDefaultWindowWidth : LayoutDefaults::kDefaultDoorWidth;
	double height = kind == QStringLiteral("window")
		? LayoutDefaults::kDefaultWindowHeight : LayoutDefaults::kDefaultDoorHeight;
	double sill = kind == QStringLiteral("window")
		? LayoutDefaults::kDefaultWindowSill : 0.0;

	if (!readFiniteDouble(obj.value(QStringLiteral("offset")), QStringLiteral("offset"), offset, error))
		return false;
	if (obj.contains(QStringLiteral("width"))
		&& !readFiniteDouble(obj.value(QStringLiteral("width")), QStringLiteral("width"), width, error))
	{
		return false;
	}
	if (obj.contains(QStringLiteral("height"))
		&& !readFiniteDouble(obj.value(QStringLiteral("height")), QStringLiteral("height"), height, error))
	{
		return false;
	}
	if (obj.contains(QStringLiteral("sill"))
		&& !readFiniteDouble(obj.value(QStringLiteral("sill")), QStringLiteral("sill"), sill, error))
	{
		return false;
	}

	if (offset < 0.0 || width <= 0.0 || height <= 0.0 || sill < 0.0)
	{
		error = QStringLiteral("门窗尺寸参数无效");
		return false;
	}

	m_id = id;
	m_wallId = wallId;
	m_kind = kind;
	m_name = obj.value(QStringLiteral("name")).toString().trimmed();
	if (m_name.isEmpty())
		m_name = (m_kind == QStringLiteral("window")) ? QStringLiteral("窗") : QStringLiteral("门");
	m_offset = offset;
	m_width = width;
	m_height = height;
	m_sill = (m_kind == QStringLiteral("door")) ? 0.0 : sill;
	return true;
}

LayoutRect OpeningItem::boundingBox() const
{
	return { m_x - m_width * 0.5, m_y - 0.15, m_width, 0.3 };
}

bool OpeningItem::containsPoint(double px, double py, double tolerance) const
{
	return std::hypot(px - m_x, py - m_y) <= qMax(tolerance, m_width * 0.5);
}

QVariantMap OpeningItem::toVariantMap() const
{
	QVariantMap map = LayoutItem::toVariantMap();
	map.insert(QStringLiteral("kind"), m_kind);
	map.insert(QStringLiteral("wallId"), m_wallId);
	map.insert(QStringLiteral("offset"), m_offset);
	map.insert(QStringLiteral("width"), m_width);
	map.insert(QStringLiteral("height"), m_height);
	map.insert(QStringLiteral("sill"), m_sill);
	return map;
}

bool OpeningItem::applyProperty(const QString& key, const QVariant& value, QString& error)
{
	if (key == QStringLiteral("offset"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("位置偏移"), val, error))
			return false;
		if (val < 0.0)
		{
			error = QStringLiteral("位置偏移不能为负数");
			return false;
		}
		m_offset = val;
		return true;
	}
	if (key == QStringLiteral("width"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("宽度"), val, error))
			return false;
		if (val < 0.3 || val > 6.0)
		{
			error = QStringLiteral("宽度应在 0.3 到 6.0 米之间");
			return false;
		}
		m_width = val;
		return true;
	}
	if (key == QStringLiteral("height"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("高度"), val, error))
			return false;
		if (val < 0.3 || val > 4.0)
		{
			error = QStringLiteral("高度应在 0.3 到 4.0 米之间");
			return false;
		}
		m_height = val;
		return true;
	}
	if (key == QStringLiteral("sill"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("窗台高"), val, error))
			return false;
		if (val < 0.0 || val > 2.5)
		{
			error = QStringLiteral("窗台高应在 0 到 2.5 米之间");
			return false;
		}
		m_sill = isDoor() ? 0.0 : val;
		return true;
	}
	if (key == QStringLiteral("wallId"))
	{
		m_wallId = value.toString().trimmed();
		return true;
	}
	return LayoutItem::applyProperty(key, value, error);
}
