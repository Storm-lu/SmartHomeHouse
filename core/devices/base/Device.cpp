#include "Device.h"

#include <QtGlobal>

Device::Device(
	const QString& id,
	const QString& name,
	QObject* parent
) : QObject(parent), m_id(id), m_name(name), m_powered(false), m_online(false)
{}

QString Device::id() const
{
	return m_id;
}

QString Device::name() const
{
	return m_name;
}

QString Device::room() const
{
	return m_room;
}

bool Device::powered() const
{
	return m_powered;
}

bool Device::online() const
{
	return m_online;
}

bool Device::isLightSource() const
{
	return false;
}

bool Device::participatesInAllOff() const
{
	return true;
}

bool Device::isAlertActive() const
{
	return false;
}

QString Device::alertMessage() const
{
	return {};
}

Device::MountingType Device::mountingType() const
{
	return MountingType::Floor;
}

bool Device::defaultPoweredOn() const
{
	return false;
}

QString Device::mountingTypeKey(MountingType mounting)
{
	switch (mounting)
	{
	case MountingType::Wall: return QStringLiteral("wall");
	case MountingType::Ceiling: return QStringLiteral("ceiling");
	case MountingType::Window: return QStringLiteral("window");
	case MountingType::Door: return QStringLiteral("door");
	case MountingType::Floor:
	default: return QStringLiteral("floor");
	}
}

bool Device::changePower(bool powered)
{
	if (!m_online)
		return false;

	if (m_powered == powered)
		return true;

	m_powered = powered;
	emit poweredChanged();
	return true;
}

bool Device::parseOnOff(const QVariant& value, bool& powered)
{
	if (value.typeId() == QMetaType::Bool)
	{
		powered = value.toBool();
		return true;
	}

	const QString text = value.toString().trimmed();
	if (text == QStringLiteral("开") || text.compare(QStringLiteral("true"), Qt::CaseInsensitive) == 0
		|| text == QStringLiteral("1"))
	{
		powered = true;
		return true;
	}
	if (text == QStringLiteral("关") || text.compare(QStringLiteral("false"), Qt::CaseInsensitive) == 0
		|| text == QStringLiteral("0"))
	{
		powered = false;
		return true;
	}
	return false;
}

bool Device::readInteger(
	const QVariant& value,
	int minimum,
	int maximum,
	const QString& label,
	int& result,
	QString& error
)
{
	bool ok = false;
	double number = 0.0;
	if (value.typeId() == QMetaType::QString)
		number = value.toString().trimmed().toDouble(&ok);
	else
		number = value.toDouble(&ok);

	if (!ok || number < minimum || number > maximum)
	{
		error = label + QStringLiteral(" 应在 ") + QString::number(minimum)
			+ QStringLiteral(" 到 ") + QString::number(maximum);
		return false;
	}

	result = qRound(number);
	return true;
}

void Device::setName(const QString& name)
{
	if (m_name == name)
		return;
	m_name = name;
	emit nameChanged();
}

void Device::setRoom(const QString& room)
{
	if (m_room == room)
		return;
	m_room = room;
	emit roomChanged();
}

void Device::setOnline(bool online)
{
	if (m_online == online)
		return;
	m_online = online;
	emit onlineChanged();
}
