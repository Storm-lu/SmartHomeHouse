#include "Sensor.h"

#include <QVariantMap>

Sensor::Sensor(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent), m_sensorType(QStringLiteral("温度"))
{}

QString Sensor::deviceType() const
{
	return QStringLiteral("Sensor");
}

QString Sensor::sensorType() const
{
	return m_sensorType;
}

double Sensor::reading() const
{
	return m_reading;
}

bool Sensor::setPowered(bool powered)
{
	return changePower(powered);
}

Device::MountingType Sensor::mountingType() const
{
	return MountingType::Wall;
}

void Sensor::setReading(double reading)
{
	if (qFuzzyCompare(m_reading, reading))
		return;

	m_reading = reading;
	emit readingChanged();
}

QVariantList Sensor::tunableProperties() const
{
	QVariantMap typeProperty;
	typeProperty.insert(QStringLiteral("key"), QStringLiteral("sensorType"));
	typeProperty.insert(QStringLiteral("label"), QStringLiteral("类型"));
	typeProperty.insert(QStringLiteral("value"), m_sensorType);
	typeProperty.insert(QStringLiteral("readOnly"), true);

	QVariantMap readingProperty;
	readingProperty.insert(QStringLiteral("key"), QStringLiteral("reading"));
	readingProperty.insert(QStringLiteral("label"), QStringLiteral("读数℃"));
	readingProperty.insert(QStringLiteral("value"), m_reading);
	readingProperty.insert(QStringLiteral("readOnly"), true);

	return QVariantList{ typeProperty, readingProperty };
}

bool Sensor::validateAction(const QString& key, const QVariant& value, QString& error) const
{
	if (key == QStringLiteral("on") || key == QStringLiteral("power"))
	{
		bool powered = false;
		if (!parseOnOff(value, powered))
		{
			error = QStringLiteral("开关只能填 开 或 关");
			return false;
		}
		return true;
	}

	// The sensor type and current reading are owned by the sensor hardware.
	error = QStringLiteral("该属性不可设置");
	return false;
}

bool Sensor::applyAction(const QString& key, const QVariant& value, QString& error)
{
	if (!validateAction(key, value, error))
		return false;

	bool powered = false;
	parseOnOff(value, powered);
	if (!setPowered(powered))
	{
		error = QStringLiteral("设备离线：") + id();
		return false;
	}
	return true;
}

QString Sensor::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，类型 %5，读数 %6")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("关闭"))
		.arg(m_sensorType)
		.arg(m_reading);
}
