#include "RoomItem.h"

#include <QtGlobal>

RoomItem::RoomItem(
	const QString& id,
	const QString& name,
	const QString& roomType,
	double x,
	double y,
	double width,
	double depth,
	const QString& floorColor
)
	: LayoutItem(id, name)
	, m_roomType(LayoutDefaults::supportedRoomTypes().contains(roomType) ? roomType : QStringLiteral("living"))
	, m_width(qMax(0.5, width))
	, m_depth(qMax(0.5, depth))
	, m_floorColor(isValidHexColor(floorColor) ? floorColor.trimmed() : LayoutDefaults::defaultFloorColorForRoomType(m_roomType))
{
	m_x = x;
	m_y = y;
	if (m_name.isEmpty())
		m_name = LayoutDefaults::roomTypeDisplayName(m_roomType);
}

QString RoomItem::roomType() const
{
	return m_roomType;
}

void RoomItem::setRoomType(const QString& roomType)
{
	if (!LayoutDefaults::supportedRoomTypes().contains(roomType))
		return;
	m_roomType = roomType;
}

QString RoomItem::roomTypeDisplayName() const
{
	return LayoutDefaults::roomTypeDisplayName(m_roomType);
}

double RoomItem::width() const
{
	return m_width;
}

void RoomItem::setWidth(double width)
{
	m_width = qMax(0.5, width);
}

double RoomItem::depth() const
{
	return m_depth;
}

void RoomItem::setDepth(double depth)
{
	m_depth = qMax(0.5, depth);
}

QString RoomItem::floorColor() const
{
	return m_floorColor;
}

bool RoomItem::setFloorColor(const QString& color)
{
	if (!isValidHexColor(color))
		return false;
	m_floorColor = color.trimmed();
	return true;
}

LayoutRect RoomItem::rect() const
{
	return { m_x, m_y, m_width, m_depth };
}

double RoomItem::area() const
{
	return m_width * m_depth;
}

QString RoomItem::itemType() const
{
	return QStringLiteral("room");
}

std::unique_ptr<LayoutItem> RoomItem::clone() const
{
	return std::make_unique<RoomItem>(*this);
}

QJsonObject RoomItem::toJson() const
{
	QJsonObject obj;
	obj.insert(QStringLiteral("id"), m_id);
	obj.insert(QStringLiteral("name"), m_name);
	obj.insert(QStringLiteral("type"), m_roomType);
	obj.insert(QStringLiteral("x"), m_x);
	obj.insert(QStringLiteral("y"), m_y);
	obj.insert(QStringLiteral("width"), m_width);
	obj.insert(QStringLiteral("depth"), m_depth);
	obj.insert(QStringLiteral("floor"), m_floorColor);
	return obj;
}

bool RoomItem::fromJson(const QJsonObject& obj, QString& error)
{
	const QString id = obj.value(QStringLiteral("id")).toString().trimmed();
	const QString name = obj.value(QStringLiteral("name")).toString().trimmed();
	if (id.isEmpty())
	{
		error = QStringLiteral("房间缺少 id");
		return false;
	}
	if (name.isEmpty())
	{
		error = QStringLiteral("房间名称不能为空");
		return false;
	}

	double x = 0.0, y = 0.0, w = 4.0, d = 4.0;
	if (!readFiniteDouble(obj.value(QStringLiteral("x")), QStringLiteral("x"), x, error)
		|| !readFiniteDouble(obj.value(QStringLiteral("y")), QStringLiteral("y"), y, error)
		|| !readFiniteDouble(obj.value(QStringLiteral("width")), QStringLiteral("width"), w, error)
		|| !readFiniteDouble(obj.value(QStringLiteral("depth")), QStringLiteral("depth"), d, error))
	{
		return false;
	}

	if (w <= 0.0 || d <= 0.0)
	{
		error = QStringLiteral("房间宽高必须大于 0");
		return false;
	}

	const QString roomType = obj.value(QStringLiteral("type")).toString().trimmed().toLower();
	m_roomType = LayoutDefaults::supportedRoomTypes().contains(roomType)
		? roomType : QStringLiteral("living");

	const QString floor = obj.value(QStringLiteral("floor")).toString().trimmed();
	m_floorColor = isValidHexColor(floor)
		? floor : LayoutDefaults::defaultFloorColorForRoomType(m_roomType);

	m_id = id;
	m_name = name;
	m_x = x;
	m_y = y;
	m_width = w;
	m_depth = d;
	return true;
}

LayoutRect RoomItem::boundingBox() const
{
	return rect();
}

bool RoomItem::containsPoint(double px, double py, double tolerance) const
{
	return rect().contains(px, py, tolerance);
}

QVariantMap RoomItem::toVariantMap() const
{
	QVariantMap map = LayoutItem::toVariantMap();
	map.insert(QStringLiteral("roomType"), m_roomType);
	map.insert(QStringLiteral("roomTypeLabel"), roomTypeDisplayName());
	map.insert(QStringLiteral("width"), m_width);
	map.insert(QStringLiteral("depth"), m_depth);
	map.insert(QStringLiteral("area"), area());
	map.insert(QStringLiteral("floor"), m_floorColor);
	return map;
}

bool RoomItem::applyProperty(const QString& key, const QVariant& value, QString& error)
{
	if (key == QStringLiteral("name"))
	{
		const QString trimmed = value.toString().trimmed();
		if (trimmed.isEmpty())
		{
			error = QStringLiteral("房间名称不能为空");
			return false;
		}
		m_name = trimmed;
		return true;
	}
	if (key == QStringLiteral("roomType") || key == QStringLiteral("type"))
	{
		const QString rt = value.toString().trimmed().toLower();
		if (!LayoutDefaults::supportedRoomTypes().contains(rt))
		{
			error = QStringLiteral("不支持的房间类型");
			return false;
		}
		m_roomType = rt;
		return true;
	}
	if (key == QStringLiteral("width"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("宽度"), val, error))
			return false;
		if (val < 0.8 || val > 30.0)
		{
			error = QStringLiteral("房间宽度应在 0.8 到 30 米之间");
			return false;
		}
		m_width = val;
		return true;
	}
	if (key == QStringLiteral("depth"))
	{
		double val = 0.0;
		if (!readVariantDouble(value, QStringLiteral("进深"), val, error))
			return false;
		if (val < 0.8 || val > 30.0)
		{
			error = QStringLiteral("房间进深应在 0.8 到 30 米之间");
			return false;
		}
		m_depth = val;
		return true;
	}
	if (key == QStringLiteral("floor"))
	{
		const QString color = value.toString().trimmed();
		if (!setFloorColor(color))
		{
			error = QStringLiteral("地板颜色格式应为 #RRGGBB");
			return false;
		}
		return true;
	}
	return LayoutItem::applyProperty(key, value, error);
}
