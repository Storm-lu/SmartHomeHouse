#include "SmartTV.h"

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

SmartTV::SmartTV(
	const QString& id,
	const QString& name,
	QObject* parent
) : Device(id, name, parent), m_source(QStringLiteral("HDMI1"))
{}

QString SmartTV::deviceType() const
{
	return QStringLiteral("SmartTV");
}

Device::MountingType SmartTV::mountingType() const
{
	return MountingType::Wall;
}

const QStringList& SmartTV::supportedSources()
{
	static const QStringList sources{
		QStringLiteral("HDMI1"),
		QStringLiteral("HDMI2"),
		QStringLiteral("TV"),
		QStringLiteral("投屏")
	};
	return sources;
}

int SmartTV::volume() const
{
	return m_volume;
}

QString SmartTV::source() const
{
	return m_source;
}

bool SmartTV::setPowered(bool powered)
{
	return changePower(powered);
}

void SmartTV::setVolume(int volume)
{
	volume = qBound(0, volume, 100);
	if (m_volume == volume)
		return;
	m_volume = volume;
	emit volumeChanged();
}

void SmartTV::setSource(const QString& source)
{
	if (m_source == source || !supportedSources().contains(source))
		return;
	m_source = source;
	emit sourceChanged();
}

QVariantList SmartTV::tunableProperties() const
{
	QVariantMap volProp;
	volProp.insert(QStringLiteral("key"), QStringLiteral("volume"));
	volProp.insert(QStringLiteral("label"), QStringLiteral("音量"));
	volProp.insert(QStringLiteral("value"), m_volume);
	volProp.insert(QStringLiteral("min"), 0);
	volProp.insert(QStringLiteral("max"), 100);

	QVariantMap srcProp;
	srcProp.insert(QStringLiteral("key"), QStringLiteral("source"));
	srcProp.insert(QStringLiteral("label"), QStringLiteral("输入源"));
	srcProp.insert(QStringLiteral("value"), m_source);
	srcProp.insert(QStringLiteral("options"), toVariantList(supportedSources()));

	return QVariantList{ volProp, srcProp };
}

bool SmartTV::validateAction(const QString& key, const QVariant& value, QString& error) const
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
	if (key == QStringLiteral("volume"))
	{
		int vol = 0;
		return readInteger(value, 0, 100, QStringLiteral("音量"), vol, error);
	}
	if (key == QStringLiteral("source"))
	{
		if (!supportedSources().contains(value.toString().trimmed()))
		{
			error = QStringLiteral("可选值：") + supportedSources().join(QStringLiteral("/"));
			return false;
		}
		return true;
	}
	error = QStringLiteral("该属性不可设置");
	return false;
}

bool SmartTV::applyAction(const QString& key, const QVariant& value, QString& error)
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
	if (key == QStringLiteral("volume"))
	{
		int vol = 0;
		readInteger(value, 0, 100, QStringLiteral("音量"), vol, error);
		setVolume(vol);
		return true;
	}
	setSource(value.toString().trimmed());
	return true;
}

QString SmartTV::describe() const
{
	return QStringLiteral("%1 %2（%3）%4，音量 %5%，输入源 %6")
		.arg(id(), name(), room(), powered() ? QStringLiteral("开启") : QStringLiteral("待机"))
		.arg(m_volume)
		.arg(m_source);
}
