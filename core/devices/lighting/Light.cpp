#include "Light.h"

#include <QtGlobal>
#include <QVariantMap>

Light::Light(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent)
{}

QString Light::deviceType() const
{
	return QStringLiteral("Light");
}

bool Light::isLightSource() const
{
	return true;
}

Device::MountingType Light::mountingType() const
{
	return MountingType::Ceiling;
}

bool Light::defaultPoweredOn() const
{
	return true;
}

int Light::brightness() const
{
	return m_brightness;
}

int Light::colorTemp() const
{
	return m_colorTemp;
}

bool Light::setPowered(bool powered)
{
	return changePower(powered);
}

void Light::setBrightness(int brightness)
{
	brightness = qBound(0, brightness, 100);

	if (m_brightness == brightness)
		return;

	m_brightness = brightness;
	emit brightnessChanged();
}

void Light::setColorTemp(int colorTemp)
{
	colorTemp = qBound(2700, colorTemp, 6500);

	if (m_colorTemp == colorTemp)
		return;

	m_colorTemp = colorTemp;
	emit colorTempChanged();
}

QVariantList Light::tunableProperties() const
{
	QVariantMap brightnessProperty;
	brightnessProperty.insert(QStringLiteral("key"), QStringLiteral("brightness"));
	brightnessProperty.insert(QStringLiteral("label"), QStringLiteral("亮度"));
	brightnessProperty.insert(QStringLiteral("value"), m_brightness);
	brightnessProperty.insert(QStringLiteral("min"), 0);
	brightnessProperty.insert(QStringLiteral("max"), 100);

	QVariantMap colorTempProperty;
	colorTempProperty.insert(QStringLiteral("key"), QStringLiteral("colorTemp"));
	colorTempProperty.insert(QStringLiteral("label"), QStringLiteral("色温"));
	colorTempProperty.insert(QStringLiteral("value"), m_colorTemp);
	colorTempProperty.insert(QStringLiteral("min"), 2700);
	colorTempProperty.insert(QStringLiteral("max"), 6500);

	return QVariantList{ brightnessProperty, colorTempProperty };
}

bool Light::validateAction(const QString& key, const QVariant& value, QString& error) const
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

	if (key == QStringLiteral("brightness"))
	{
		int brightnessValue = 0;
		return readInteger(value, 0, 100, QStringLiteral("亮度"), brightnessValue, error);
	}

	if (key == QStringLiteral("colorTemp"))
	{
		int colorTempValue = 0;
		return readInteger(value, 2700, 6500, QStringLiteral("色温"), colorTempValue, error);
	}

	error = QStringLiteral("该属性不可设置");
	return false;
}

bool Light::applyAction(const QString& key, const QVariant& value, QString& error)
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

	if (key == QStringLiteral("brightness"))
	{
		int brightnessValue = 0;
		readInteger(value, 0, 100, QStringLiteral("亮度"), brightnessValue, error);
		setBrightness(brightnessValue);
		return true;
	}

	int colorTempValue = 0;
	readInteger(value, 2700, 6500, QStringLiteral("色温"), colorTempValue, error);
	setColorTemp(colorTempValue);
	return true;
}

QString Light::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，亮度 %5，色温 %6")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("关闭"))
		.arg(m_brightness)
		.arg(m_colorTemp);
}
