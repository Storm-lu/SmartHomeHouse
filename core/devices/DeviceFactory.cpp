#include "DeviceFactory.h"

#include "climate/AirConditioner.h"
#include "curtains/Curtain.h"
#include "lighting/Light.h"
#include "security/DoorLock.h"
#include "sensors/Sensor.h"

namespace
{
	QString canonicalType(const QString& type)
	{
		if (type.compare(QStringLiteral("Light"), Qt::CaseInsensitive) == 0
			|| type.compare(QStringLiteral("light"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("Light");
		if (type.compare(QStringLiteral("AirConditioner"), Qt::CaseInsensitive) == 0
			|| type.compare(QStringLiteral("ac"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("AirConditioner");
		if (type.compare(QStringLiteral("Curtain"), Qt::CaseInsensitive) == 0
			|| type.compare(QStringLiteral("curtain"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("Curtain");
		if (type.compare(QStringLiteral("Sensor"), Qt::CaseInsensitive) == 0
			|| type.compare(QStringLiteral("sensor"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("Sensor");
		if (type.compare(QStringLiteral("DoorLock"), Qt::CaseInsensitive) == 0
			|| type.compare(QStringLiteral("doorlock"), Qt::CaseInsensitive) == 0
			|| type.compare(QStringLiteral("lock"), Qt::CaseInsensitive) == 0)
			return QStringLiteral("DoorLock");
		return {};
	}
}

QStringList DeviceFactory::supportedTypes()
{
	return {
		QStringLiteral("Light"),
		QStringLiteral("AirConditioner"),
		QStringLiteral("Curtain"),
		QStringLiteral("Sensor"),
		QStringLiteral("DoorLock")
	};
}

QString DeviceFactory::displayName(const QString& type)
{
	const QString canonical = canonicalType(type);
	if (canonical == QStringLiteral("Light"))
		return QStringLiteral("灯");
	if (canonical == QStringLiteral("AirConditioner"))
		return QStringLiteral("空调");
	if (canonical == QStringLiteral("Curtain"))
		return QStringLiteral("窗帘");
	if (canonical == QStringLiteral("Sensor"))
		return QStringLiteral("温度传感器");
	if (canonical == QStringLiteral("DoorLock"))
		return QStringLiteral("门锁");
	return {};
}

Device* DeviceFactory::create(
	const QString& type,
	const QString& id,
	const QString& name,
	QString* error
)
{
	const QString canonical = canonicalType(type);
	if (canonical == QStringLiteral("Light"))
		return new Light(id, name);
	if (canonical == QStringLiteral("AirConditioner"))
		return new AirConditioner(id, name);
	if (canonical == QStringLiteral("Curtain"))
		return new Curtain(id, name);
	if (canonical == QStringLiteral("Sensor"))
		return new Sensor(id, name);
	if (canonical == QStringLiteral("DoorLock"))
		return new DoorLock(id, name);

	if (error)
		*error = QStringLiteral("不支持的设备类型：") + type;
	return nullptr;
}
