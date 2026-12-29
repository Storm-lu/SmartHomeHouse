#include "Curtain.h"

#include <QVariantMap>

Curtain::Curtain(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent)
{}

QString Curtain::deviceType() const
{
	return QStringLiteral("Curtain");
}

int Curtain::opening() const
{
	return m_opening;
}

bool Curtain::setPowered(bool powered)
{
	return changePower(powered);
}

Device::MountingType Curtain::mountingType() const
{
	return MountingType::Window;
}

void Curtain::setOpening(int opening)
{
	opening = qBound(0, opening, 100);

	if (m_opening == opening)
		return;

	m_opening = opening;
	emit openingChanged();
}

QVariantList Curtain::tunableProperties() const
{
	QVariantMap openingProperty;
	openingProperty.insert(QStringLiteral("key"), QStringLiteral("open"));
	openingProperty.insert(QStringLiteral("label"), QStringLiteral("开合度"));
	openingProperty.insert(QStringLiteral("value"), m_opening);
	openingProperty.insert(QStringLiteral("min"), 0);
	openingProperty.insert(QStringLiteral("max"), 100);
	return QVariantList{ openingProperty };
}

bool Curtain::validateAction(const QString& key, const QVariant& value, QString& error) const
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

	if (key == QStringLiteral("open"))
	{
		int openingValue = 0;
		return readInteger(value, 0, 100, QStringLiteral("开合度"), openingValue, error);
	}

	error = QStringLiteral("该属性不可设置");
	return false;
}

bool Curtain::applyAction(const QString& key, const QVariant& value, QString& error)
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

	int openingValue = 0;
	readInteger(value, 0, 100, QStringLiteral("开合度"), openingValue, error);
	setOpening(openingValue);
	return true;
}

QString Curtain::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，开合度 %5")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("关闭"))
		.arg(m_opening);
}
