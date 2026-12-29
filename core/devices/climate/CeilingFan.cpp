#include "CeilingFan.h"

#include <QVariantMap>

CeilingFan::CeilingFan(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent)
{}

QString CeilingFan::deviceType() const
{
	return QStringLiteral("CeilingFan");
}

Device::MountingType CeilingFan::mountingType() const
{
	return MountingType::Ceiling;
}

int CeilingFan::speed() const
{
	return m_speed;
}

bool CeilingFan::setPowered(bool powered)
{
	return changePower(powered);
}

void CeilingFan::setSpeed(int speed)
{
	speed = qBound(1, speed, 3);
	if (m_speed == speed)
		return;
	m_speed = speed;
	emit speedChanged();
}

QVariantList CeilingFan::tunableProperties() const
{
	QVariantMap speedProperty;
	speedProperty.insert(QStringLiteral("key"), QStringLiteral("speed"));
	speedProperty.insert(QStringLiteral("label"), QStringLiteral("风速档位"));
	speedProperty.insert(QStringLiteral("value"), m_speed);
	speedProperty.insert(QStringLiteral("min"), 1);
	speedProperty.insert(QStringLiteral("max"), 3);
	return QVariantList{ speedProperty };
}

bool CeilingFan::validateAction(const QString& key, const QVariant& value, QString& error) const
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

	if (key == QStringLiteral("speed"))
	{
		int speedValue = 0;
		return readInteger(value, 1, 3, QStringLiteral("风速档位"), speedValue, error);
	}

	error = QStringLiteral("该属性不可设置");
	return false;
}

bool CeilingFan::applyAction(const QString& key, const QVariant& value, QString& error)
{
	if (!validateAction(key, value, error))
		return false;

	if (key == QStringLiteral("on") || key == QStringLiteral("power"))
	{
		bool powered = false;
		parseOnOff(value, powered);
		if (!setPowered(powered))
		{
			error = QStringLiteral("设备离线：") + id();
			return false;
		}
		return true;
	}

	int speedValue = 0;
	readInteger(value, 1, 3, QStringLiteral("风速档位"), speedValue, error);
	setSpeed(speedValue);
	return true;
}

QString CeilingFan::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，%5 档")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("关闭"))
		.arg(m_speed);
}
