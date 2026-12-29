#include "AirPurifier.h"

#include <QVariantMap>

namespace
{
	QVariantList toVariantList(const QStringList& values)
	{
		QVariantList list;
		for (const QString& v : values)
			list.append(v);
		return list;
	}
}

AirPurifier::AirPurifier(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent), m_mode(QStringLiteral("自动"))
{
	refreshSimulatedPm25();
}

QString AirPurifier::deviceType() const
{
	return QStringLiteral("AirPurifier");
}

Device::MountingType AirPurifier::mountingType() const
{
	return MountingType::Floor;
}

const QStringList& AirPurifier::supportedModes()
{
	static const QStringList modes{
		QStringLiteral("自动"),
		QStringLiteral("睡眠"),
		QStringLiteral("强力")
	};
	return modes;
}

QString AirPurifier::mode() const
{
	return m_mode;
}

int AirPurifier::pm25() const
{
	return m_pm25;
}

void AirPurifier::refreshSimulatedPm25()
{
	int next = 42;
	if (powered())
	{
		if (m_mode == QStringLiteral("强力"))
			next = 6;
		else if (m_mode == QStringLiteral("自动"))
			next = 14;
		else
			next = 22;
	}
	if (m_pm25 != next)
	{
		m_pm25 = next;
		emit pm25Changed();
	}
}

bool AirPurifier::setPowered(bool powered)
{
	const bool ok = changePower(powered);
	if (ok)
		refreshSimulatedPm25();
	return ok;
}

void AirPurifier::setMode(const QString& mode)
{
	if (m_mode == mode || !supportedModes().contains(mode))
		return;
	m_mode = mode;
	emit modeChanged();
	refreshSimulatedPm25();
}

QVariantList AirPurifier::tunableProperties() const
{
	QVariantMap modeProp;
	modeProp.insert(QStringLiteral("key"), QStringLiteral("mode"));
	modeProp.insert(QStringLiteral("label"), QStringLiteral("净化模式"));
	modeProp.insert(QStringLiteral("value"), m_mode);
	modeProp.insert(QStringLiteral("options"), toVariantList(supportedModes()));

	QVariantMap pmProp;
	pmProp.insert(QStringLiteral("key"), QStringLiteral("pm25"));
	pmProp.insert(QStringLiteral("label"), QStringLiteral("PM2.5"));
	pmProp.insert(QStringLiteral("value"), m_pm25);
	pmProp.insert(QStringLiteral("readOnly"), true);

	return QVariantList{ modeProp, pmProp };
}

bool AirPurifier::validateAction(const QString& key, const QVariant& value, QString& error) const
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
	if (key == QStringLiteral("mode"))
	{
		if (!supportedModes().contains(value.toString().trimmed()))
		{
			error = QStringLiteral("可选值：") + supportedModes().join(QStringLiteral("/"));
			return false;
		}
		return true;
	}
	error = QStringLiteral("该属性不可设置");
	return false;
}

bool AirPurifier::applyAction(const QString& key, const QVariant& value, QString& error)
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
	setMode(value.toString().trimmed());
	return true;
}

QString AirPurifier::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，模式 %5，PM2.5 %6 µg/m³")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("待机"), m_mode)
		.arg(m_pm25);
}
