#include "DevicePlacementItem.h"

#include "../devices/DeviceFactory.h"

#include <QJsonObject>
#include <QJsonValue>

#include <cmath>

namespace
{
	QString canonicalDeviceType(const QString& type)
	{
		for (const QString& supported : DeviceFactory::supportedTypes())
		{
			if (type.compare(supported, Qt::CaseInsensitive) == 0)
				return supported;
		}
		if (type.compare(QStringLiteral("ac"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("AirConditioner");
		if (type.compare(QStringLiteral("lock"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("DoorLock");
		return {};
	}
}

DevicePlacementItem::DevicePlacementItem(
	const QString& id,
	const QString& deviceType,
	const QString& name,
	const QString& roomId,
	double x,
	double y
)
	: LayoutItem(id, name)
	, m_deviceType(canonicalDeviceType(deviceType))
	, m_roomId(roomId.trimmed())
{
	if (m_deviceType.isEmpty())
		m_deviceType = QStringLiteral("Light");
	if (m_name.isEmpty())
		m_name = DeviceFactory::displayName(m_deviceType);
	m_x = x;
	m_y = y;
}

QString DevicePlacementItem::deviceType() const
{
	return m_deviceType;
}

void DevicePlacementItem::setDeviceType(const QString& deviceType)
{
	const QString canonical = canonicalDeviceType(deviceType);
	if (!canonical.isEmpty())
		m_deviceType = canonical;
}

QString DevicePlacementItem::roomId() const
{
	return m_roomId;
}

void DevicePlacementItem::setRoomId(const QString& roomId)
{
	m_roomId = roomId.trimmed();
}

QString DevicePlacementItem::attachedToId() const
{
	return m_attachedToId;
}

void DevicePlacementItem::setAttachedToId(const QString& attachedToId)
{
	m_attachedToId = attachedToId.trimmed();
}

bool DevicePlacementItem::powered() const
{
	return m_powered;
}

void DevicePlacementItem::setPowered(bool powered)
{
	m_powered = powered;
}

const QVariantMap& DevicePlacementItem::properties() const
{
	return m_properties;
}

void DevicePlacementItem::setProperties(const QVariantMap& properties)
{
	m_properties = properties;
}

void DevicePlacementItem::setPropertyValue(const QString& key, const QVariant& value)
{
	m_properties.insert(key, value);
}

QString DevicePlacementItem::itemType() const
{
	return QStringLiteral("device");
}

std::unique_ptr<LayoutItem> DevicePlacementItem::clone() const
{
	return std::make_unique<DevicePlacementItem>(*this);
}

QJsonObject DevicePlacementItem::toJson() const
{
	QJsonObject obj;
	obj.insert(QStringLiteral("id"), m_id);
	obj.insert(QStringLiteral("name"), m_name);
	obj.insert(QStringLiteral("type"), m_deviceType);
	obj.insert(QStringLiteral("roomId"), m_roomId);
	if (!m_attachedToId.isEmpty())
		obj.insert(QStringLiteral("attachedToId"), m_attachedToId);
	obj.insert(QStringLiteral("x"), m_x);
	obj.insert(QStringLiteral("y"), m_y);
	obj.insert(QStringLiteral("rotation"), m_rotation);
	obj.insert(QStringLiteral("powered"), m_powered);

	QJsonObject propsObj;
	for (auto it = m_properties.constBegin(); it != m_properties.constEnd(); ++it)
		propsObj.insert(it.key(), QJsonValue::fromVariant(it.value()));
	obj.insert(QStringLiteral("properties"), propsObj);
	return obj;
}

bool DevicePlacementItem::fromJson(const QJsonObject& obj, QString& error)
{
	const QString id = obj.value(QStringLiteral("id")).toString().trimmed();
	const QString rawType = obj.value(QStringLiteral("type")).toString().trimmed();
	const QString canonical = canonicalDeviceType(rawType);
	if (id.isEmpty())
	{
		error = QStringLiteral("设备缺少 id");
		return false;
	}
	if (canonical.isEmpty())
	{
		error = QStringLiteral("不支持的设备类型：") + rawType;
		return false;
	}

	double x = 0.0, y = 0.0, rotation = 0.0;
	if (!readFiniteDouble(obj.value(QStringLiteral("x")), QStringLiteral("x"), x, error)
		|| !readFiniteDouble(obj.value(QStringLiteral("y")), QStringLiteral("y"), y, error))
	{
		return false;
	}
	if (obj.contains(QStringLiteral("rotation"))
		&& !readFiniteDouble(obj.value(QStringLiteral("rotation")), QStringLiteral("rotation"), rotation, error))
	{
		return false;
	}

	bool powered = false;
	if (obj.contains(QStringLiteral("powered")))
	{
		if (!obj.value(QStringLiteral("powered")).isBool())
		{
			error = QStringLiteral("设备的 powered 应为布尔值");
			return false;
		}
		powered = obj.value(QStringLiteral("powered")).toBool();
	}

	QVariantMap props;
	if (obj.contains(QStringLiteral("properties")))
	{
		if (!obj.value(QStringLiteral("properties")).isObject())
		{
			error = QStringLiteral("设备的 properties 应为对象");
			return false;
		}
		const QJsonObject propsObj = obj.value(QStringLiteral("properties")).toObject();
		for (auto it = propsObj.constBegin(); it != propsObj.constEnd(); ++it)
			props.insert(it.key(), it.value().toVariant());
	}

	m_id = id;
	m_deviceType = canonical;
	m_name = obj.value(QStringLiteral("name")).toString().trimmed();
	if (m_name.isEmpty())
		m_name = DeviceFactory::displayName(m_deviceType);
	m_roomId = obj.value(QStringLiteral("roomId")).toString().trimmed();
	m_attachedToId = obj.value(QStringLiteral("attachedToId")).toString().trimmed();
	m_x = x;
	m_y = y;
	m_rotation = normalizeAngle(rotation);
	m_powered = powered;
	m_properties = props;
	return true;
}

LayoutRect DevicePlacementItem::boundingBox() const
{
	return { m_x - 0.25, m_y - 0.25, 0.5, 0.5 };
}

bool DevicePlacementItem::containsPoint(double px, double py, double tolerance) const
{
	return std::hypot(px - m_x, py - m_y) <= tolerance;
}

QVariantMap DevicePlacementItem::toVariantMap() const
{
	QVariantMap map = LayoutItem::toVariantMap();
	map.insert(QStringLiteral("deviceType"), m_deviceType);
	map.insert(QStringLiteral("deviceTypeLabel"), DeviceFactory::displayName(m_deviceType));
	map.insert(QStringLiteral("roomId"), m_roomId);
	map.insert(QStringLiteral("attachedToId"), m_attachedToId);
	map.insert(QStringLiteral("powered"), m_powered);
	map.insert(QStringLiteral("properties"), m_properties);
	return map;
}

bool DevicePlacementItem::applyProperty(const QString& key, const QVariant& value, QString& error)
{
	if (key == QStringLiteral("name"))
	{
		const QString trimmed = value.toString().trimmed();
		if (trimmed.isEmpty())
		{
			error = QStringLiteral("设备名称不能为空");
			return false;
		}
		m_name = trimmed;
		return true;
	}
	if (key == QStringLiteral("roomId"))
	{
		m_roomId = value.toString().trimmed();
		return true;
	}
	if (key == QStringLiteral("attachedToId"))
	{
		m_attachedToId = value.toString().trimmed();
		return true;
	}
	if (key == QStringLiteral("powered"))
	{
		m_powered = value.toBool();
		return true;
	}
	return LayoutItem::applyProperty(key, value, error);
}
