#include "Room.h"

#include "../devices/base/Device.h"

#include <QStringList>

Room::Room(const QString& name, QObject* parent)
	: QObject(parent), m_name(name)
{}

Room::~Room()
{
	// Device destructors remove themselves from the QObject child list.
	for (Device* device : m_devices)
		delete device;
	m_devices.clear();
}

QString Room::name() const
{
	return m_name;
}

const QList<Device*>& Room::devices() const
{
	return m_devices;
}

int Room::deviceCount() const
{
	return static_cast<int>(m_devices.size());
}

int Room::activeDeviceCount() const
{
	int count = 0;
	for (const Device* device : m_devices)
	{
		if (device->powered())
			++count;
	}
	return count;
}

bool Room::hasActiveLight() const
{
	for (const Device* device : m_devices)
	{
		if (device->isLightSource() && device->powered())
			return true;
	}
	return false;
}

bool Room::addDevice(Device* device)
{
	if (!device)
		return false;

	device->setParent(this);
	device->setRoom(m_name);
	device->setOnline(true);
	m_devices.append(device);
	return true;
}

bool Room::removeDevice(const QString& id)
{
	const QString target = id.trimmed();
	for (int i = 0; i < m_devices.size(); ++i)
	{
		Device* device = m_devices.at(i);
		if (device->id() == target)
		{
			m_devices.removeAt(i);
			delete device;
			return true;
		}
	}
	return false;
}

bool Room::setAllPower(bool powered, QString* error)
{
	for (Device* device : m_devices)
	{
		if (!powered && !device->participatesInAllOff())
			continue;
		if (!device->setPowered(powered))
		{
			if (error)
				*error = QStringLiteral("设备离线：") + device->id();
			return false;
		}
	}
	return true;
}

bool Room::setLightPower(bool powered, QString* error)
{
	for (Device* device : m_devices)
	{
		if (device->isLightSource() && !device->setPowered(powered))
		{
			if (error)
				*error = QStringLiteral("设备离线：") + device->id();
			return false;
		}
	}
	return true;
}

QString Room::describe() const
{
	QStringList lines;
	lines.append(QStringLiteral("【%1】").arg(m_name));
	for (const Device* device : m_devices)
		lines.append(device->describe());
	return lines.join(QStringLiteral("\n"));
}
