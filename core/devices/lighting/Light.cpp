#include "Light.h"

#include <QtGlobal>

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

int Light::brightness() const
{
	return m_brightness;
}

void Light::setBrightness(int brightness)
{
	brightness = qBound(0, brightness, 100);

	if (m_brightness == brightness)
		return;

	m_brightness = brightness;
	emit brightnessChanged();
}