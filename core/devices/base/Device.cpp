#include "Device.h"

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

bool Device::powered() const
{
	return m_powered;
}

bool Device::online() const
{
	return m_online;
}

bool Device::setPowered(bool powered)
{
	if (!m_online)
		return false;

	if (m_powered == powered)
	{
		return true;
	}

	m_powered = powered;

	emit poweredChanged();
	return true;
}

void Device::setName(const QString& name)
{
	if (m_name == name)
		return;
	m_name = name;
	emit nameChanged();
}

void Device::setOnline(bool online)
{
	if (m_online == online)
		return;
	m_online = online;
	emit onlineChanged();
}