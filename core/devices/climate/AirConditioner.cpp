#include "AirConditioner.h"

#include <QVariantMap>

namespace
{
	QVariantList jsonStringList(const QStringList& values)
	{
		QVariantList list;
		for (const QString& value : values)
			list.append(value);
		return list;
	}
}

AirConditioner::AirConditioner(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent), m_mode(QStringLiteral("制冷"))
{}

QString AirConditioner::deviceType() const
{
	return QStringLiteral("AirConditioner");
}

const QStringList& AirConditioner::supportedModes()
{
	static const QStringList modes{
		QStringLiteral("制冷"),
		QStringLiteral("制热"),
		QStringLiteral("除湿"),
		QStringLiteral("送风")
	};
	return modes;
}

int AirConditioner::targetTemperature() const
{
	return m_targetTemperature;
}

QString AirConditioner::mode() const
{
	return m_mode;
}

bool AirConditioner::setPowered(bool powered)
{
	return changePower(powered);
}

Device::MountingType AirConditioner::mountingType() const
{
	return MountingType::Wall;
}

void AirConditioner::setTargetTemperature(int targetTemperature)
{
	targetTemperature = qBound(16, targetTemperature, 30);

	if (m_targetTemperature == targetTemperature)
		return;

	m_targetTemperature = targetTemperature;
	emit targetTemperatureChanged();
}

void AirConditioner::setMode(const QString& mode)
{
	if (m_mode == mode || !supportedModes().contains(mode))
		return;

	m_mode = mode;
	emit modeChanged();
}

QVariantList AirConditioner::tunableProperties() const
{
	QVariantMap temperatureProperty;
	temperatureProperty.insert(QStringLiteral("key"), QStringLiteral("temp"));
	temperatureProperty.insert(QStringLiteral("label"), QStringLiteral("目标温度"));
	temperatureProperty.insert(QStringLiteral("value"), m_targetTemperature);
	temperatureProperty.insert(QStringLiteral("min"), 16);
	temperatureProperty.insert(QStringLiteral("max"), 30);

	QVariantMap modeProperty;
	modeProperty.insert(QStringLiteral("key"), QStringLiteral("mode"));
	modeProperty.insert(QStringLiteral("label"), QStringLiteral("模式"));
	modeProperty.insert(QStringLiteral("value"), m_mode);
	modeProperty.insert(QStringLiteral("options"), jsonStringList(supportedModes()));

	return QVariantList{ temperatureProperty, modeProperty };
}

bool AirConditioner::validateAction(const QString& key, const QVariant& value, QString& error) const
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

	if (key == QStringLiteral("temp"))
	{
		int temperature = 0;
		return readInteger(value, 16, 30, QStringLiteral("目标温度"), temperature, error);
	}

	if (key == QStringLiteral("mode"))
	{
		const QString modeValue = value.toString();
		if (!supportedModes().contains(modeValue))
		{
			error = QStringLiteral("可选值：") + supportedModes().join(QStringLiteral("/"));
			return false;
		}
		return true;
	}

	error = QStringLiteral("该属性不可设置");
	return false;
}

bool AirConditioner::applyAction(const QString& key, const QVariant& value, QString& error)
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

	if (key == QStringLiteral("temp"))
	{
		int temperature = 0;
		readInteger(value, 16, 30, QStringLiteral("目标温度"), temperature, error);
		setTargetTemperature(temperature);
		return true;
	}

	setMode(value.toString());
	return true;
}

QString AirConditioner::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，目标温度 %5，模式 %6")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("关闭"))
		.arg(m_targetTemperature)
		.arg(m_mode);
}
